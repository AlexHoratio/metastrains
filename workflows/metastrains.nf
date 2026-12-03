/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */
include { FASTQC                 } from '../modules/nf-core/fastqc/main'
include { MULTIQC                } from '../modules/nf-core/multiqc/main'
include { paramsSummaryMap       } from 'plugin/nf-schema'
include { paramsSummaryMultiqc   } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { softwareVersionsToYAML } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { methodsDescriptionText } from '../subworkflows/local/utils_nfcore_metastrains_pipeline'

include { SAMTOOLS_FAIDX         } from '../modules/nf-core/samtools/faidx/main'

include { ALIGN_TO_ASSEMBLIES    } from '../subworkflows/local/align_to_assemblies/main'
include { CALL_VARIANTS          } from '../subworkflows/local/call_variants/main'
include { PHASE_HAPLOTYPES       } from '../subworkflows/local/phase_haplotypes/main'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */

workflow METASTRAINS {
    take:
    ch_samplesheet              // channel: [ val(meta), path(short_reads_1), path(short_reads_2), path(long_reads), path(assembly_fasta), path(assembly_gfa) ]
    multiqc_config
    multiqc_logo
    multiqc_methods_description
    outdir

    main:

    def ch_versions = channel.empty()
    def ch_multiqc_files = channel.empty()


    /////////////////////////
    // Align to assemblies //
    /////////////////////////

    ch_input_for_alignment = ch_samplesheet.map { meta, short_reads_1, short_reads_2, long_reads, assembly_fasta, _assembly_gfa ->
        def reads = []
        if (short_reads_1 && short_reads_2) {
            reads = [short_reads_1, short_reads_2]
        }
        else if (short_reads_1) {
            reads = [short_reads_1]
        }
        if (long_reads) {
            reads = [long_reads]
        }
        [meta, reads, assembly_fasta]
    }

    ALIGN_TO_ASSEMBLIES(
        ch_input_for_alignment
    )


    /////////////////////////
    //    Filter contigs   //
    /////////////////////////
    // TODO: Filter contigs...


    /////////////////////////
    //    Call variants    //
    /////////////////////////

    ch_input_for_samtools_faidx = ch_input_for_alignment.map { meta, _reads, assembly_fasta ->
        [meta, assembly_fasta, []]
    }

    SAMTOOLS_FAIDX(
        ch_input_for_samtools_faidx,
        [],
    )

    ch_assembly_fai = SAMTOOLS_FAIDX.out.fai // channel: [ val(meta), [ fai ] ]

    ch_input_for_variant_calling = ch_input_for_alignment
        .join(ch_assembly_fai)
        .join(ALIGN_TO_ASSEMBLIES.out.bam)
        .join(ALIGN_TO_ASSEMBLIES.out.bai)

    CALL_VARIANTS(
        ch_input_for_variant_calling
    )





    /////////////////////////
    //   Phase haplotypes  //
    /////////////////////////

    ch_input_for_phasing_2 = CALL_VARIANTS.out.vcf
        .map { meta, vcf -> [[id: meta.id], meta, vcf] }
        .combine(ALIGN_TO_ASSEMBLIES.out.bam, by:0)
        .combine(ALIGN_TO_ASSEMBLIES.out.bai, by:0)
        .combine(
            ch_input_for_variant_calling.map { meta, _reads, assembly_fasta, _assembly_fai, _bam, _bai ->
                [meta, assembly_fasta]
            }, by:0
        )
        .combine(ch_assembly_fai, by:0)
        .map {
            _meta_id, meta, vcf, bam, bai, fa, fai ->
            [meta, bam, bai, vcf, fa, fai]
        }

    PHASE_HAPLOTYPES(
        ch_input_for_phasing_2
    )


    //
    // Collate and save software versions
    //
    def topic_versions = channel.topic("versions")
        .distinct()
        .branch { entry ->
            versions_file: entry instanceof Path
            versions_tuple: true
        }

    def topic_versions_string = topic_versions.versions_tuple
        .map { process, tool, version ->
            [process[process.lastIndexOf(':') + 1..-1], "  ${tool}: ${version}"]
        }
        .groupTuple(by: 0)
        .map { process, tool_versions ->
            tool_versions.unique().sort()
            "${process}:\n${tool_versions.join('\n')}"
        }

    def ch_collated_versions = softwareVersionsToYAML(ch_versions.mix(topic_versions.versions_file))
        .mix(topic_versions_string)
        .collectFile(
            storeDir: "${outdir}/pipeline_info",
            name: 'nf_core_' + 'metastrains_software_' + 'mqc_' + 'versions.yml',
            sort: true,
            newLine: true,
        )

    //
    // MODULE: MultiQC
    //
    ch_multiqc_files = ch_multiqc_files.mix(ch_collated_versions)
    def ch_summary_params = paramsSummaryMap(workflow, parameters_schema: "nextflow_schema.json")
    def ch_workflow_summary = channel.value(paramsSummaryMultiqc(ch_summary_params))
    ch_multiqc_files = ch_multiqc_files.mix(ch_workflow_summary.collectFile(name: 'workflow_summary_mqc.yaml'))
    def ch_multiqc_custom_methods_description = multiqc_methods_description
        ? file(multiqc_methods_description, checkIfExists: true)
        : file("${projectDir}/assets/methods_description_template.yml", checkIfExists: true)
    def ch_methods_description = channel.value(methodsDescriptionText(ch_multiqc_custom_methods_description))
    ch_multiqc_files = ch_multiqc_files.mix(ch_methods_description.collectFile(name: 'methods_description_mqc.yaml', sort: true))
    MULTIQC(
        ch_multiqc_files.flatten().collect().map { files ->
            [
                [id: 'metastrains'],
                files,
                multiqc_config
                    ? file(multiqc_config, checkIfExists: true)
                    : file("${projectDir}/assets/multiqc_config.yml", checkIfExists: true),
                multiqc_logo ? file(multiqc_logo, checkIfExists: true) : [],
                [],
                [],
            ]
        }
    )

    emit:
    multiqc_report = MULTIQC.out.report.map { _meta, report -> [report] }.toList() // channel: /path/to/multiqc_report.html
    versions       = ch_versions                                                   // channel: [ path(versions.yml) ]
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
 */
