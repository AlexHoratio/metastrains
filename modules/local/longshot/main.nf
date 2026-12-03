// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process LONGSHOT {
    tag "$meta.id"
    label 'process_medium'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/f0/f0e0b773c57a742dff2f62ed98a07d9200573e9b6b729fb9557106a9d6f1ef7a/data'
        : 'community.wave.seqera.io/library/longshot:1.0.0--fe55246915212f7a'}"

    input:
    tuple val(meta), path(bam), path(bai), path(ref), path(ref_fai)

    output:
    tuple val(meta), path("*.vcf.gz"), emit: vcf
    tuple val("${task.process}"), val('longshot'), eval("longshot --version | sed 's/^\s*Longshot: variant caller (SNVs) for long-read sequencing data //'"), topic: versions, emit: versions_longshot

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    longshot \\
        $args \\
        -b ${bam} \\
        -f ${ref} \\
        -o ${prefix}.vcf 

    gzip ${prefix}.vcf
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    echo "" | gzip > ${prefix}.vcf.gz
    """
}
