version 1.0

# MobiDL 2.0 - MobiDL 2 is a collection of tools wrapped in WDL to be used in any WDL pipelines.
# Copyright (C) 2021 MoBiDiC
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.

task get_version {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2026-09-07"
	}

	input {
		String path_exe = "bcftools"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}


	command <<<
		~{path_exe} --version | head -1
	>>>

	output {
		String version = read_string(stdout())
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task norm {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.1"
		date: "2026-09-15"
	}

	input {
		String path_exe = "bcftools"

		File vcf
		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".norm"

		File refFasta
		File refFai = refFasta + ".fai"

		## Common options
		Boolean version = true
		String? regions
		File? regionsFile
		String? targets
		File? targetsFile
		String outputType = "z"

		## Specific options
		String? checkRef
		Boolean removeDuplicates = false
		String? rmDupType
		Boolean splitMA = false
		String multiallelicType = "both"
		Boolean normalize = true
		Boolean strictFilter = false
		Int siteWin = 1000

		Int threads = 12
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}


	Map[String,String] extType = {"v" : ".vcf", "u" : ".bcf", "z" : ".vcf.gz", "b" : ".bcf.gz"}
	Map[String,String] idxType = {"v" : "", "u" : "csi", "z" : "tbi", "b" : "csi"}
	Map[String,Boolean] idx = {"v" : false, "u" : true, "z" : true, "b" : true}

	String ext = extType[outputType]
	String idxFmt = idxType[outputType]
	Boolean index = idx[outputType]

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String outputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"

	String multiallelics = if splitMA then "-~{multiallelicType}" else "+~{multiallelicType}"
	String indexCmd = if index then "bcftools index --~{idxFmt} ~{outputFile}" else ""
	#String indexCmd = "~{true="-W" false="" index}~{idxFmt}"  # Include in main cmd with newer bcftools

	command <<<

		if [[ ! -f ~{outputFile} ]]; then
			mkdir -p $(dirname ~{outputFile})
		fi

		~{path_exe} norm \
			--output ~{outputFile} \
			~{true="" false="--no-version" version} \
			~{default="" "--regions " + regions} \
			~{default="" "--regions-file " + regionsFile} \
			~{default="" "--targets " + targets} \
			~{default="" "--targets-file " + targetsFile} \
			--output-type ~{outputType} \
			--fasta-ref ~{refFasta} \
			~{default="" "--check-ref " + checkRef} \
			~{true="--remove-duplicates" false="" removeDuplicates} \
			~{default="" "--rm-dup " + rmDupType} \
			--multiallelics ~{multiallelics} \
			~{true="" false="--do-not-normalize" normalize} \
			~{true="--strict-filter" false="" strictFilter} \
			--threads ~{threads - 1} \
			--site-win ~{siteWin} \
			~{vcf}

		~{indexCmd}

	>>>

	output {
		File outputvcf = outputFile
		File? outputidx = outputFile + "." + idxFmt
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		vcf: {
			description: "VCF/BCF file to left-align and normalize indels (extension: '.vcf.gz|.bcf')",
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output',
			category: 'Output path/name option'
		}
		name: {
			description: 'Output file base name [default: sub(basename(in),subString,"")].',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Extension to remove from the input file [default: "\\.(vcf|bcf)(\\.gz)?$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
			category: 'Output path/name option'
		}
		suffix: {
			description: 'Suffix to add for the output file (e.g sample.suffix.bam)[default: ".merge"]',
			category: 'Output path/name option'
		}
		refFasta: {
			description: 'Reference used to merge in gvcf mode',
			category: 'Required'
		}
		refFai: {
			description: 'Path to the reference file index (format: fai)',
			category: 'Required'
		}
		version: {
			description: 'Append version and command line to the header [default: true]',
			category: 'Tool option (Common)'
		}
		regions: {
			description: "Restrict to comma-separated list of regions",
			category: 'Tool option (Common)'
		}
		regionsFile: {
			description: "Restrict to regions listed in a file",
			category: 'Tool option (Common)'
		}
		targets: {
			description: "Similar to 'regions' but streams rather than index-jumps",
			category: 'Tool option (Common)'
		}
		targetsFile: {
			description: "Similar to 'regionsFile' but streams rather than index-jumps",
			category: 'Tool option (Common)'
		}
		outputType: {
			description: '"b" compressed BCF; "u" uncompressed BCF; "z" compressed VCF; "v" uncompressed VCF [default: "z"]',
			category: 'Tool option (Common)'
		}
		checkRef: {
			description: 'Check REF alleles and exit (e), warn (w), exclude (x), or set (s) bad sites [default: e]',
			category: 'Tool option'
		}
		removeDuplicates: {
			description: 'Remove duplicate lines of the same type.',
			category: 'Tool option'
		}
		rmDupType: {
			description: 'Remove duplicate snps|indels|both|all|none (implies removeDuplicates)',
			category: 'Tool option'
		}
		splitMA: {
			description: "Split (true) or join (false) multiallelics sites [default= false]",
			category: 'Tool option'
		}
		multiallelicType: {
			description: "Type of Multiallelics to treat for split/join (type: snps|indels|both|any) [default: both]",
			category: 'Tool option'
		}
		normalize: {
			description: 'Normalize indels (with -m or -c s) [default: true]',
			category: 'Tool option'
		}
		strictFilter: {
			description: "When merging (-m+), merged site is PASS only if all sites being merged PASS [default: false]",
			category: 'Tool option'
		}
		siteWin: {
			description: "Buffer for sorting lines which changed position during realignment [default: 1000]",
			category: 'Tool option'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task view {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.0"
		date: "2026-09-15"
	}

	input {
		String path_exe = "bcftools"

		File vcf
		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".view"

		## Common options
		Boolean version = true
		String? regions
		File? regionsFile
		String? targets
		File? targetsFile
		String outputType = "z"

		## Specific options
		Boolean trimUnseen = false
		String? include

		Int threads = 12
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}


	Map[String,String] extType = {"v" : ".vcf", "u" : ".bcf", "z" : ".vcf.gz", "b" : ".bcf.gz"}
	Map[String,String] idxType = {"v" : "", "u" : "csi", "z" : "tbi", "b" : "csi"}
	Map[String,Boolean] idx = {"v" : false, "u" : true, "z" : true, "b" : true}

	String ext = extType[outputType]
	String idxFmt = idxType[outputType]
	Boolean index = idx[outputType]

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String outputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"
	String indexCmd = if index then "bcftools index --~{idxFmt} ~{outputFile}" else ""
	#String indexCmd = "~{true="-W" false="" index}~{idxFmt}"  # Include in main cmd with newer bcftools

	command <<<

		if [[ ! -f ~{outputFile} ]]; then
			mkdir -p $(dirname ~{outputFile})
		fi

		~{path_exe} view \
			~{true="" false="--no-version" version} \
			~{default="" "--regions " + regions} \
			~{default="" "--regions-file " + regionsFile} \
			~{default="" "--targets " + targets} \
			~{default="" "--targets-file " + targetsFile} \
			--output-type ~{outputType} \
			~{true="--trim-unseen-alleles" false="" trimUnseen} \
			~{default="" '--include "' + include}~{true='"' false="" defined(include)} \
			--output ~{outputFile} \
			--threads ~{threads - 1} \
			~{vcf}

		~{indexCmd}

	>>>

	output {
		File outputvcf = outputFile
		File? outputidx = outputFile + "." + idxFmt
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		vcf: {
			description: "VCF/BCF file to left-align and normalize indels (extension: '.vcf.gz|.bcf')",
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output',
			category: 'Output path/name option'
		}
		name: {
			description: 'Output file base name [default: sub(basename(in),subString,"")].',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Extension to remove from the input file [default: "\\.(vcf|bcf)(\\.gz)?$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
			category: 'Output path/name option'
		}
		suffix: {
			description: 'Suffix to add for the output file (e.g namesuffix.vcf)[default: ".view"]',
			category: 'Output path/name option'
		}
		version: {
			description: 'Append version and command line to the header [default: true]',
			category: 'Tool option (Common)'
		}
		regions: {
			description: "Restrict to comma-separated list of regions",
			category: 'Tool option (Common)'
		}
		regionsFile: {
			description: "Restrict to regions listed in a file",
			category: 'Tool option (Common)'
		}
		targets: {
			description: "Similar to 'regions' but streams rather than index-jumps",
			category: 'Tool option (Common)'
		}
		targetsFile: {
			description: "Similar to 'regionsFile' but streams rather than index-jumps",
			category: 'Tool option (Common)'
		}
		outputType: {
			description: '"b" compressed BCF; "u" uncompressed BCF; "z" compressed VCF; "v" uncompressed VCF [default: "z"]',
			category: 'Tool option (Common)'
		}
		trimUnseen: {
			description: 'remove the unseen allele <*> or <NON_REF> at variant sites',
			category: 'Tool option'
		}
		include: {
			description: 'include sites for which this expression is true.',
			category: 'Tool option'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task sort {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.0"
		date: "2026-09-15"
	}

	input {
		String path_exe = "bcftools"

		File vcf
		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".sort"

		## Common options
		Boolean version = true
		String? regions
		File? regionsFile
		String? targets
		File? targetsFile
		String outputType = "z"

		Int threads = 12
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}


	Map[String,String] extType = {"v" : ".vcf", "u" : ".bcf", "z" : ".vcf.gz", "b" : ".bcf.gz"}
	Map[String,String] idxType = {"v" : "", "u" : "csi", "z" : "tbi", "b" : "csi"}
	Map[String,Boolean] idx = {"v" : false, "u" : true, "z" : true, "b" : true}

	String ext = extType[outputType]
	String idxFmt = idxType[outputType]
	Boolean index = idx[outputType]

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String outputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"
	String indexCmd = if index then "bcftools index --~{idxFmt} ~{outputFile}" else ""
	#String indexCmd = "~{true="-W" false="" index}~{idxFmt}"  # Include in main cmd with newer bcftools

	command <<<

		if [[ ! -f ~{outputFile} ]]; then
			mkdir -p $(dirname ~{outputFile})
		fi

		~{path_exe} sort \
			--output-type ~{outputType} \
			-m ~{memory}M \
			--output ~{outputFile} \
			~{vcf}

		~{indexCmd}

	>>>

	output {
		File outputvcf = outputFile
		File? outputidx = outputFile + "." + idxFmt
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		vcf: {
			description: "VCF/BCF file to left-align and normalize indels (extension: '.vcf.gz|.bcf')",
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output',
			category: 'Output path/name option'
		}
		name: {
			description: 'Output file base name [default: sub(basename(in),subString,"")].',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Extension to remove from the input file [default: "\\.(vcf|bcf)(\\.gz)?$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
			category: 'Output path/name option'
		}
		suffix: {
			description: 'Suffix to add for the output file (e.g namesuffix.vcf)[default: ".view"]',
			category: 'Output path/name option'
		}
		outputType: {
			description: '"b" compressed BCF; "u" uncompressed BCF; "z" compressed VCF; "v" uncompressed VCF [default: "z"]',
			category: 'Tool option (Common)'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task filltags {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.0"
		date: "2026-09-22"
	}

	input {
		String path_exe = "bcftools"

		File vcf
		String outputPath
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".fill-tags"

		## Common options
		Boolean version = true
		String? regions
		File? regionsFile
		String? targets
		File? targetsFile
		String outputType = "z"

		## Specific options
		Array[String] expressions

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}

	Map[String,String] extType = {"v" : ".vcf", "u" : ".bcf", "z" : ".vcf.gz", "b" : ".bcf.gz"}
	Map[String,String] idxType = {"v" : "", "u" : "csi", "z" : "tbi", "b" : "csi"}
	Map[String,Boolean] idx = {"v" : false, "u" : true, "z" : true, "b" : true}

	String ext = extType[outputType]
	String idxFmt = idxType[outputType]
	Boolean index = idx[outputType]

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String outputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"
	String indexCmd = if index then "bcftools index --~{idxFmt} ~{outputFile}" else ""
	#String indexCmd = "~{true="-W" false="" index}~{idxFmt}"  # Include in main cmd with newer bcftools

	command <<<

		if [[ ! -f ~{outputFile} ]]; then
			mkdir -p $(dirname ~{outputFile})
		fi

		~{path_exe} +fill-tags \
			--output-type ~{outputType} \
			--output ~{outputFile} \
			~{vcf} \
			-- -t '~{sep="','" expressions}'

		~{indexCmd}

	>>>

	output {
		File outputvcf = outputFile
		File? outputidx = outputFile + "." + idxFmt
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		vcf: {
			description: "VCF/BCF file to left-align and normalize indels (extension: '.vcf.gz|.bcf')",
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output',
			category: 'Output path/name option'
		}
		name: {
			description: 'Output file base name [default: sub(basename(in),subString,"")].',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Extension to remove from the input file [default: "\\.(vcf|bcf)(\\.gz)?$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
			category: 'Output path/name option'
		}
		suffix: {
			description: 'Suffix to add for the output file (e.g namesuffix.vcf)[default: ".view"]',
			category: 'Output path/name option'
		}
		outputType: {
			description: '"b" compressed BCF; "u" uncompressed BCF; "z" compressed VCF; "v" uncompressed VCF [default: "z"]',
			category: 'Tool option (Common)'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task index {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.0"
		date: "2026-09-22"
	}

	input {
		String path_exe = "bcftools"

		File vcf
		String outputPath
		String subdir = ""
		String? name

		Int threads = 12
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}

	String oi = "~{outputPath}/~{subdir}/~{basename(vcf)}.tbi"

	command <<<

		~{path_exe} index \
			--tbi \
			~{vcf}
		
		mv ~{vcf}.tbi ~{oi}

	>>>

	output {
		File index = oi
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "bcftools"]',
			category: 'System'
		}
		vcf: {
			description: "VCF/BCF file to left-align and normalize indels (extension: '.vcf.gz|.bcf')",
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output',
			category: 'Output path/name option'
		}
		name: {
			description: 'Output file base name [default: sub(basename(in),subString,"")].',
			category: 'Output path/name option'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
		apptainer_img: {
			description: 'Sets the apptainer image you want to use [default: bcftools:1.17]',
			category: 'System'
		}
	}
}

task mpileupCall {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.1.0"
		date: "2026-09-22"
	}

	input {
		String path_exe = "bcftools"
		String argsPileup = "-Ou"
		String argsCall = "-mv"

		File refFasta
		File refFai = refFasta + ".fai"
		File bam
		File bamIndex

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(sam|bam|cram)$"
		String subStringReplace = ""
		String suffix = ".call"

		## Common options
		String? regions
		File? regionsFile
		String? targets
		File? targetsFile
		String outputType = "v"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "bcftools:1.17"
	}

	Map[String,String] extType = {"v" : ".vcf", "u" : ".bcf", "z" : ".vcf.gz", "b" : ".bcf.gz"}
	Map[String,String] idxType = {"v" : "", "u" : "csi", "z" : "tbi", "b" : "csi"}
	Map[String,Boolean] idx = {"v" : false, "u" : true, "z" : true, "b" : true}

	String ext = extType[outputType]
	String idxFmt = idxType[outputType]
	Boolean index = idx[outputType]

	String? baseName = if defined(name) then name else sub(basename(bam),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"
	String indexCmd = if index then "bcftools index --~{idxFmt} ~{OutputFile}" else ""
	#String indexCmd = "~{true="-W" false="" index}~{idxFmt}"  # Include in main cmd with newer bcftools

	command <<<

		if [[ ! -f "~{OutputFile}" ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		~{path_exe} mpileup \
			~{argsPileup} -f "~{refFasta}" \
			~{"-r " + regions} \
			~{"-R " + regionsFile} \
			~{"-t " + targets} \
			~{"-T " + targetsFile} \
			"~{bam}" \
			| bcftools call ~{argsCall} \
				--output-type ~{outputType} \
				--output "~{OutputFile}"

		~{indexCmd}

	>>>

	output {
		File outputVcf = OutputFile
		File? outputIdx = OutputFile + "." + idxFmt
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}
}

task GTfromIDs {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "bcftools"
		String csvtkExe = "csvtk"

		String idList
		File vcf

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = "_mqc.tsv"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "bcftools_csvtk:1.17"
	}

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		# 1) Query by 'ID' field (PROS: independant from genome version)
		snpListFile=snpIDs.list
		tempFile=queried.tsv
		echo "~{idList}" | tr ',' '\n' > "$snpListFile"
		bcftools query \
			--include 'ID==@snpIDs.list' \
			--format '%ID[\t%GT]\n' \
			"~{vcf}" > "$tempFile"
		# MEMO: If NO identito found -> add at least 1 dummy row, for join at (2) to work even though
		if [[ "$(cat "$tempFile" | wc -l)" -eq "0" ]] ; then
			(echo "rsID"; bcftools query --list-samples "~{vcf}") |
				"~{csvtkExe}" transpose --tabs -o "$tempFile"
		fi
		# 2) Join (on rsID) with list of expected identito SNP, to enforce 'Not found':
		debugFinal=finalDebug.tsv
		"~{csvtkExe}" join \
			--tabs --no-header-row \
			--left-join --na "0/0" \
			--fields 1 \
			-o "$debugFinal" \
			"$snpListFile" "$tempFile"
		# 3) Add header, sort rsID (to match GeneMapper order) and transpose (to have format complient with MultiQC):
		"~{csvtkExe}" add-header "$debugFinal" \
			--tabs \
			--names rsID,"$(bcftools query --list-samples "~{vcf}" | "~{csvtkExe}" transpose)" |
			"~{csvtkExe}" sort \
				--tabs \
				--keys rsID:u --levels rsID:"$snpListFile" |
				"~{csvtkExe}" transpose \
					--tabs \
					-o "~{OutputFile}"

	>>>

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	output {
		File outputFile = "~{OutputFile}"
	}
}

task GTfromSnpsBed {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "bcftools"
		String csvtkExe = "csvtk"

		File? snpsBed  # 4th col of BED = rsID
		File vcf  # Eg: Produced by 'pileup+call'

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = "_mqc.tsv"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "bcftools_csvtk:1.17"
	}

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/Identito~{suffix}"  # Fixed name (for mQC), with sampleName inside file

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		# Handle empty 'queried_tsv' by always adding a dummy row:
		# (otherwise later join fail on empty 'queried_tsv')
		(echo -e "chrF\t123\t0/0"; "~{path_exe}" query -f '%CHROM\t%POS\t[%GT]\n' "~{vcf}") > filled_query.tsv

		# Keep only 4 first cols of BED (to work both on 4-cols and 6-cols BED):
		cut -f 1-4 "~{snpsBed}" > first_four.bed

		# Join on vcf POS and 3rd col of BED (and CHROM):
		# MEMO: Left-join to keep also 'not found' SNPs (GT = '0/0')
		"~{csvtkExe}" join \
			--num-cpus ~{threads} \
			--tabs --no-header-row -f '1,3;1,2' --left-join --na "0/0" \
			--out-file joint.tsv \
			first_four.bed filled_query.tsv

		# Bellow file used to enforce sort order of SNP (based on snpsBed):
		cut -f4 "~{snpsBed}" > identito_IDs.list

		cut -f 4,5 joint.tsv \
			| "~{csvtkExe}" sort --tabs --no-header-row --keys 1:u --levels 1:identito_IDs.list \
			| "~{csvtkExe}" add-header --tabs --names rsID,~{baseName} \
			| "~{csvtkExe}" transpose --tabs --out-file "~{OutputFile}"

	>>>

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	output {
		File outputFile = "~{OutputFile}"
	}
}

task stats {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "bcftools"

		File? vcfIndex
		File vcf

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".hc"
		String ext = ".stats.txt"

		Int threads = 1
		Int memory = 2500
		String apptainer_img = "bcftools:1.17"
	}

	String? baseName = if defined(name) then name else sub(basename(vcf),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}~{ext}"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		"~{path_exe}" stats "~{vcf}" > "~{OutputFile}"

	>>>

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	output {
		File outputFile = "~{OutputFile}"
	}
}
