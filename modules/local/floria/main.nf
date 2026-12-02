// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process FLORIA {
    tag "${meta.id}"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/11/1145c8809b49b34c6597a5738a1ac3801f56e03bd74c8285a0955a38e2aae276/data'
        : 'community.wave.seqera.io/library/floria:0.0.2--edf02425783e700d'}"

    input:
    tuple val(meta), path(bam), path(bai), path(vcf), path(ref), path(ref_fai)

    output:
    tuple val(meta), path("${prefix}/contig_ploidy_info.tsv"), emit: contig_ploidy_info
    tuple val(meta), path("${prefix}/*/*.haplosets"), optional: true, emit: haplosets
    tuple val(meta), path("${prefix}/*/*.vartigs"), optional: true, emit: vartigs
    tuple val(meta), path("${prefix}/*/reads_without_snps.tsv"), optional: true, emit: reads_without_snps
    tuple val(meta), path("${prefix}/*/vartig_info.txt"), optional: true, emit: vartig_info
    tuple val(meta), path("${prefix}/*/long_reads/*.fastq"), optional: true, emit: haploset_long_reads
    tuple val(meta), path("${prefix}/*/short_reads/*.fastq"), optional: true, emit: haploset_short_reads
    tuple val("${task.process}"), val('floria'), eval("floria --version | sed \"s/floria //g\"  "), topic: versions, emit: versions_floria

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    prefix = task.ext.prefix ?: "${meta.id}"

    """
    floria \\
        -b ${bam} \\
        -v ${vcf} \\
        -r ${ref} \\
        -t ${task.cpus} \\
        -o ${prefix} \\
        ${args}

    """

    stub:
    prefix = task.ext.prefix ?: "${meta.id}"

    """
    touch ${prefix}/contig_ploidy_info.tsv
    """
}
