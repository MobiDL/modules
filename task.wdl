task RENAME {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "gatk"

		File refDict
		File bam

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(sam|bam|cram)$"
		String subStringReplace = ""
		String suffix = ".markdup.bam"

		Int threads
		Int memory = 2500
		String apptainer_img = "gatk4:4.6.2.0"
	}

	String? baseName = if defined(name) then name else sub(basename(bam),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi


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
