//
//  Indexes assemblies, aligns reads, and outputs sorted BAM files with indexes
//

include { MINIMAP2_INDEX     } from '../../../modules/nf-core/minimap2/index/main'
include { MINIMAP2_ALIGN     } from '../../../modules/nf-core/minimap2/align/main'

workflow ALIGN_TO_ASSEMBLIES {

    take:
    ch_input_for_alignment // channel: [ val(meta), path(reads), path(assembly_fasta), path(assembly_gfa) ]
    // ch_reads       // channel: [ val(meta), path(fastq) ]
    // ch_input_assembly_fasta  // channel: [ val(meta), path(fasta) ]

    main:
    ch_versions = channel.empty()

    ch_input_assembly_fasta = ch_input_for_alignment.map { meta, _reads, assembly_fasta ->
        [meta, assembly_fasta]
    }
    
    MINIMAP2_INDEX ( ch_input_assembly_fasta )
    ch_versions = ch_versions.mix(MINIMAP2_INDEX.out.versions_minimap2)

    ch_reads = ch_input_for_alignment.map { meta, reads, _assembly_fasta ->
        [meta, reads]
    }

    MINIMAP2_ALIGN ( 
        ch_reads, 
        MINIMAP2_INDEX.out.index,
        true,
        'bai',
        false,
        false
    )
    ch_versions = ch_versions.mix(MINIMAP2_ALIGN.out.versions_minimap2)

    emit:
    bam      = MINIMAP2_ALIGN.out.bam           // channel: [ val(meta), [ bam ] ]
    bai      = MINIMAP2_ALIGN.out.index          // channel: [ val(meta), [ bai ] ]
    versions = ch_versions
}
