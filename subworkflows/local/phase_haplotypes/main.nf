// TODO nf-core: If in doubt look at other nf-core/subworkflows to see how we are doing things! :)
//               https://github.com/nf-core/modules/tree/master/subworkflows
//               You can also ask for help via your pull request or on the #subworkflows channel on the nf-core Slack workspace:
//               https://nf-co.re/join
// TODO nf-core: A subworkflow SHOULD import at least two modules

include { FLORIA } from '../../../modules/local/floria/main'

workflow PHASE_HAPLOTYPES {
    take:
    ch_input_for_phasing // channel: [ val(meta), path(bam), path(bai), path(vcf), path(ref), path(ref_fai) ]

    main:

    // TODO.... add strainy too

    FLORIA(
        ch_input_for_phasing
    )

    emit:
    contig_ploidy_info = FLORIA.out.contig_ploidy_info // channel: [ val(meta), path(contig_ploidy_info.tsv) ]
}
