//
// Calling variants from reads, reference, and BAM file.
//

include { FREEBAYES } from '../../../modules/nf-core/freebayes/main'
include { LONGSHOT } from '../../../modules/local/longshot/main'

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
    ch_versions = ch_versions.mix(FREEBAYES.out.versions_freebayes)

    ch_freebayes_vcf = FREEBAYES.out.vcf.map{meta, vcf -> 
        def new_meta = meta + [variant_caller: 'FREEBAYES']
        [new_meta, vcf]
    }


    LONGSHOT(
        ch_input_for_variant_calling.map { meta, _reads, fa, fai, bam, bai ->
            [meta, bam, bai, fa, fai]
        }
    )
    ch_versions = ch_versions.mix(LONGSHOT.out.versions_longshot)

    ch_longshot_vcf = LONGSHOT.out.vcf.map{meta, vcf -> 
        def new_meta = meta + [variant_caller: 'LONGSHOT']
        [new_meta, vcf]
    }


    ch_vcf = ch_freebayes_vcf.mix(ch_longshot_vcf)

    emit:
    vcf      = ch_vcf // channel: [ val(meta), path(vcf) ]
    versions = ch_versions
}
