//
// Calling variants from reads, reference, and BAM file.
//

include { FREEBAYES } from '../../../modules/nf-core/freebayes/main'

workflow CALL_VARIANTS {
    take:
    ch_input_for_variant_calling // channel: [ val(meta), path(reads), path(assembly_fasta), path(assembly_fai), path(bam), path(bai) ]

    main:
    ch_versions = channel.empty()

    // TODO.. add longshot (maybe Clair3)

    ch_bam_bai_for_freebayes = ch_input_for_variant_calling.map { meta, _reads, _fa, _fai, bam, bai ->
        [meta, bam, bai, [], [], []]
    }

    ch_assembly_fasta_for_freebayes = ch_input_for_variant_calling.map { meta, _reads, fa, _fai, _bam, _bai ->
        [meta, fa]
    }

    ch_assembly_fai_for_freebayes = ch_input_for_variant_calling.map { meta, _reads, _fa, fai, _bam, _bai ->
        [meta, fai]
    }

    FREEBAYES(
        ch_bam_bai_for_freebayes,
        ch_assembly_fasta_for_freebayes,
        ch_assembly_fai_for_freebayes,
        [[], []],
        [[], []],
        [[], []],
    )

    emit:

    // TODO.... add different callers and make sure caller identity is passed
    vcf      = FREEBAYES.out.vcf // channel: [ val(meta), [ vcf ] ]
    versions = ch_versions
}
