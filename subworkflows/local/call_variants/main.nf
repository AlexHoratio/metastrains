//
// Calling variants from reads, reference, and BAM file.
//

include { FREEBAYES } from '../../../modules/nf-core/freebayes/main'

workflow CALL_VARIANTS {

    take:
    ch_input_for_variant_calling // channel: [ val(meta), path(reads), path(assembly_fasta) ]
    ch_assembly_fai // channel: [ val(meta), [ fai ] ]
    ch_bam // channel: [ val(meta), [ bam ] ]
    ch_bai // channel: [ val(meta), [ bai ] ]

    main:
    ch_versions = channel.empty()

    ch_assembly_fasta_for_freebayes = ch_input_for_variant_calling.map { meta, _reads, assembly_fasta ->
        [meta, assembly_fasta]
    }

    ch_assembly_fai_for_freebayes = ch_assembly_fai.map { meta, fai ->
        [meta, fai]
    }

    ch_alignment_for_freebayes = ch_bam.join(ch_bai).map {
        meta, bam, bai -> [meta, bam, bai, [], [], []]
    }

    FREEBAYES (
        ch_alignment_for_freebayes,
        ch_assembly_fasta_for_freebayes,
        ch_assembly_fai_for_freebayes,
        [[], []],
        [[], []],
        [[], []]
    )

    // TODO.... add different callers and make sure caller identity is passed
    emit:
    vcf      = FREEBAYES.out.vcf           // channel: [ val(meta), [ vcf ] ]
    versions = ch_versions
}
