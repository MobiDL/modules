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

task findFiles {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2021-04-28"
	}

	input {
		String path

		String? regexpName
		String? regexpPath

		Int? maxDepth
		Int? minDepth

		Int? uid
		Int? gid

		Boolean readable = false
		Boolean writable = false
		Boolean executable = false

		Int threads = 1
		Int memory = 2400
	}


	String regexpNameOpt = if defined(regexpName) then "-name \"~{regexpName}\" " else ""
	String regexpPathOpt = if defined(regexpPath) then "-path \"~{regexpPath}\" " else ""

	command <<<

		find ~{path} \
			~{default="" "-maxdepth " + maxDepth} \
			~{default="" "-mindepth " + minDepth} \
			~{default="" "-uid " + uid} \
			~{default="" "-gid " + gid} \
			~{true="-readable" false="" readable} \
			~{true="-writable" false="" writable} \
			~{true="-executable" false="" executable} \
			~{regexpPathOpt} \
			~{regexpNameOpt}

	>>>

	output {
		Array[File] files = read_lines(stdout())
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		path: {
			description: "Path where find will work on.",
			category: 'Required'
		}
		regexpName: {
			description: "Base of file name (the path with the leading directories removed) matches shell pattern pattern.",
			category: 'Tool option'
		}
		regexpPath: {
			description: "File name matches shell pattern pattern. The metacharacters do not treat `/' or `.' specially.",
			category: 'Tool option'
		}
		maxDepth: {
			description: "Descend at most levels (a non-negative integer) levels of directories below the starting-points.",
			category: 'Tool option'
		}
		minDepth: {
			description: "Do not apply any tests or actions at levels less than levels (a non-negative integer).",
			category: 'Tool option'
		}
		uid: {
			description: "File's numeric user ID is n.",
			category: 'Tool option'
		}
		gid: {
			description: "File's numeric group ID is n.",
			category: 'Tool option'
		}
		readable: {
			description: "Matches files which are readable.",
			category: 'Tool option'
		}
		writable: {
			description: "Matches files which are writable.",
			category: 'Tool option'
		}
		executable: {
			description: "Matches files which are executable and directories which are searchable (in a file name resolution sense).",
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
	}
}

###########
# USELESS #
###########
# In MobiDL v1, only used as input to GATK 'splitInterval'
# But 'splitInterval' support direct BED format
# (source: https://gatk.broadinstitute.org/hc/en-us/articles/360036899592-SplitIntervals)
#
task convertBedToIntervals {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-07-30"
	}

	input {
		File bed

		String outputPath = "."
		String? name

		String ext =".intervals"

		Int threads = 1
		Int memory = 2400
		String? apptainer_img = "ubuntu:22.04"
	}

	String? outputName = if defined(name) then name else sub(basename(bed),".bed", "")
	String OutputFile = "~{outputPath}/~{outputName}~{ext}"

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		grep -E -v "^track|^browser|^#" "~{bed}" \
			| awk -F "\t" '{
				if($2 == $3){
					$3++
				}
				$2++;
				print $1":"$2"-"$3;
			}' > "~{OutputFile}"

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		bed: {
			description: 'Input bed to convert.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output. [default: "."]',
			category: 'Output path/name option'
		}
		name: {
			description: 'Basename of the output file. [default: sub(basename(bed), ".bed")]',
			category: 'Output path/name option'
		}
		ext: {
			description: 'Extension of the output file. [default: ".intervals"]',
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
			description: 'Sets the apptainer image you want to use [default: ubuntu:22.04]',
			category: 'System'
		}
	}
}

task makeLink {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-08-10"
	}

	input {
		File inFile

		String outputPath = "."
		String? name

		Boolean softLink = false

		Int threads = 1
		Int memory = 2400
	}


	String? outputName = if defined(name) then name else basename(inFile)
	String OutputFile = "~{outputPath}/~{outputName}"

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		if [[ ! -f ~{OutputFile} ]]; then
			ln \
				~{true="-s" false="" softLink} \
				~{inFile} \
				~{OutputFile}
		else
			1>&2 echo "[WARN][$(date +'%Y-%m-%d')] Link of ~{OutputFile} failed : file already exist !"
		fi

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inFile: {
			description: 'Input bed to convert.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where was generated output.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Basename of the output file. [default: basename(inFile)]',
			category: 'Output path/name option'
		}
		softLink: {
			description: 'Make soft link (-s). [default: false]',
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
	}
}

task concatenateFiles {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2021-04-13"
	}

	input {
		String? exe
		Array[File] inFiles

		Boolean gzip = false

		String? outputPath
		String? name
		String subString = "^[0-9]+\\-"
		String subStringReplace = ""
		String ext = ".gz"

		Int threads = 1
		Int memory = 2400
	}


	# String? baseName = if defined(name) then name else sub(basename(in[0]),subString,subStringReplace)
	# String outputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	String? cmd_exe = if defined(exe) then exe else if gzip then "zcat" else "cat"
	String compress = if gzip then " | gzip " else ""

	String? baseNameTemp = if defined(name) then name else sub(basename(inFiles[0]),subString,subStringReplace)
	String? baseName = if gzip then sub(select_first([baseNameTemp,""]),ext,"") else "~{baseNameTemp}~{ext}"
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	command <<<
		echo "name: ~{name}"
		echo "baseNameTemp: ~{baseNameTemp}"
		echo "baseName: ~{baseName}"
		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		~{cmd_exe} ~{sep=" " inFiles} ~{compress} > "~{OutputFile}"

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		exe: {
			description: 'Executable to launch [Default: cat or zcat].',
			category: 'Required'
		}
		inFiles: {
			description: 'Array of files.',
			category: 'Required'
		}
		gzip: {
			description: 'Switch to the use of zcat (i.e. compressed files on input) [Default: false]',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(Files[0]),subString,"")]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: "^[0-9]+\\-"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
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
	}
}

task wget {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-10-05"
	}

	input {
		String path_exe = "wget"

		String inURL
		String? outputPath
		String? name
		String subString = ".*/(.*)$"
		String subStringReplace = "$1"

		Boolean forceHTML = false
		File? configuration
		Boolean timestamping = false
		String? user
		String? password
		Boolean recursive = false
		Int? recursiveLVL
		Boolean convertLinks = false
		Boolean mirror = false
		Boolean pageRequisites = false

		Array[String]? extAccept
		Array[String]? extReject
		Array[String]? repAccept
		Array[String]? repReject

		Int threads = 1
		Int memory = 2400
	}


	String? baseName = if defined(name) then name else sub(inURL,subString,subStringReplace)
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	Boolean extAcceptDefined = defined(extAccept)
	Boolean extRejectDefined = defined(extReject)
	Boolean repAcceptDefined = defined(repAccept)
	Boolean repRejectDefined = defined(repReject)

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		~{path_exe} \
			~{true="--force-html" false="" forceHTML} \
			~{default="" "--config " + configuration} \
			~{true="--timestamping" false="" timestamping} \
			~{default="" "--user " + user} \
			~{default="" "--password " + password} \
			~{true="--recursive" false="" recursive} \
			~{default="" "--level " + recursiveLVL} \
			~{true="--convert-links" false="" convertLinks} \
			~{true="--mirror" false="" mirror} \
			~{true="--page-requisites" false="" pageRequisites} \
			~{true="--accept" false="" extAcceptDefined} ~{sep="," select_first([extAccept,[]])} \
			~{true="--reject" false="" extRejectDefined} ~{sep="," select_first([extReject,[]])} \
			~{true="--include-directories" false="" repAcceptDefined} ~{sep="," select_first([repAccept,[]])} \
			~{true="--exclude-directories" false="" repRejectDefined} ~{sep="," select_first([repReject,[]])} \
			~{inURL} \
			-O ~{OutputFile}

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "wget"]',
			category: 'System'
		}
		inURL: {
			description: 'Url of the input file.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(basename(inURL),subString,subStringReplace)]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: ".*/(.*)$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: "$1"]',
			category: 'Output path/name option'
		}
		forceHTML: {
			description: 'Force to resolve inputs as HTML [default: false]',
			category: 'Tool option'
		}
		configuration: {
			description: 'Use a specific config file.',
			category: 'Tool option'
		}
		timestamping: {
			description: 'Do not download files if they are not more recent than locally [default: false]',
			category: 'Tool option'
		}
		user: {
			description: 'Define the user for FTP and HTTP (use with caution because it will appear in clear)',
			category: 'Tool option'
		}
		password: {
			description: 'Define the password for FTP and HTTP (use with caution because it will appear in clear)',
			category: 'Tool option'
		}
		recursive: {
			description: 'Turn on/off recursive mode [default: false]',
			category: 'Tool option'
		}
		recursiveLVL: {
			description: 'Level of maximal recursivity',
			category: 'Tool option'
		}
		convertLinks: {
			description: 'Convert links locally into HTML and CSS [default: false]',
			category: 'Tool option'
		}
		mirror: {
			description: 'Activate timestamping and recursive to infinity [default: false]',
			category: 'Tool option'
		}
		pageRequisites: {
			description: 'Get all images and others to display HTML pages [default: false]',
			category: 'Tool option'
		}
		extAccept: {
			description: 'Array of accepted extensions.',
			category: 'Tool option'
		}
		extReject: {
			description: 'Array of rejected extensions.',
			category: 'Tool option'
		}
		repAccept: {
			description: 'Array of accepted directories.',
			category: 'Tool option'
		}
		repReject: {
			description: 'Array of rejected directories.',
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
	}
}

task gzip {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-10-06"
	}

	input {
		String path_exe = "gzip"

		String inFile
		String? outputPath
		String? name
		String subString = ""
		String subStringReplace = ""
		String ext = ".gz"

		Boolean decompress = false
		Int levelCompression = 6
		Boolean recursive = false

		Int threads = 1
		Int memory = 2400
	}


	String? baseNameTemp = if defined(name) then name else sub(basename(inFile),subString,subStringReplace)
	String? baseName = if decompress then sub(select_first([baseNameTemp,""]),ext,"") else "~{baseNameTemp}~{ext}"
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		~{path_exe} \
			~{true="--decompress" false="" decompress} \
			-~{levelCompression} \
			--stdout \
			~{inFile} \
			> ~{OutputFile}

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		path_exe: {
			description: 'Path used as executable [default: "gzip"]',
			category: 'System'
		}
		inFile: {
			description: 'Path of the input file.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(basename(inFile),subString,subStringReplace)]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: ""]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ""]',
			category: 'Output path/name option'
		}
		ext: {
			description: 'Extension of the output (compress) or input (decompress) file [default: ".gz"]',
			category: 'Tool option'
		}
		decompress: {
			description: 'Enable decompression mode [default: false]',
			category: 'System'
		}
		levelCompression: {
			description: 'Set compression level [default: 6]',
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
	}
}

task sortgtf {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-12-01"
		source: "https://www.biostars.org/p/306859/#306895"
	}

	input {
		String inGTF
		String? outputPath
		String? name
		String subString = ".(gtf|gff)$"
		String subStringReplace = ".sorted.$1"

		Int threads = 1
		Int memory = 2400
	}


	String? baseName = if defined(name) then name else sub(basename(inGTF),subString,subStringReplace)
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		(grep -v "Parent=" ~{inGTF}|sort -k1,1 -k4,4n -k5,5n;grep "Parent=" ~{inGTF}|sort -k1,1 -k4,4n -k5,5n)| sort -k1,1 -k4,4n -s > ~{OutputFile}

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inGTF: {
			description: 'Path of the input file.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(basename(inGTF),subString,subStringReplace)]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: ".(gtf|gff)$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ".sorted.$1"]',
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
	}
}

task fai2bed {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2020-12-07"
		source: "https://bioinformatics.stackexchange.com/questions/91/how-to-convert-fasta-to-bed#answer-108"
	}

	input {
		String inFai
		String? outputPath
		String? name
		String subString = "\\.?(fa)?(sta)?\\.fai$"
		String subStringReplace = ".bed"

		Int threads = 1
		Int memory = 2400
	}


	String? baseName = if defined(name) then name else sub(basename(inFai),subString,subStringReplace)
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	command <<<

		if [[ ! -d $(dirname ~{OutputFile}) ]]; then
			mkdir -p $(dirname ~{OutputFile})
		fi

		awk 'BEGIN {FS="\t"}; {print $1 FS "0" FS $2}' ~{inFai} > ~{OutputFile}

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inFai: {
			description: 'Path of the input file.',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(basename(inFai),subString,subStringReplace)]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: "\\.?(fa)?(sta)?\\.fai$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: ".bed"]',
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
	}
}

task nanoVar2Bed {
	meta {
		author: "Thomas GUIGNARD"
		email: "t-guignard(at)chu-montpellier.fr"
		version: "0.0.3"
		date: "2021-04-06"
	}

	input {
		File inputNanovar
		String? outputPath
		String? name
		String subString = "\\.tsv$"
		String subStringReplace = "_igv_sorted.bed"

		Int threads = 1
		Int memory = 2400
	}


	String? baseName = if defined(name) then name else sub(basename(inputNanovar),subString,subStringReplace)
	String OutputFile = if defined(outputPath) then "~{outputPath}/~{baseName}" else "~{baseName}"

	command <<<

		if [[ ! -d ~{outputPath} ]]; then
			mkdir -p ~{outputPath}
		fi

		awk 'BEGIN{OFS="\t"}{print $1,$2,$2+$3,$5,$12,$8,$2,$2+$3}' ~{inputNanovar} |
		awk -F '\t' -v OFS='\t' '{y=$1"\t"$2"\t"$4; a[y]=$0}END{for (y in a) print a[y]}' |
		awk -F '\t' -v OFS='\t' '{
			x=$4;
			y=$1"\t"$2"\t"$3"\t"$4;
			d[y]=$1"\t"$2"\t"$3;
			b[y]=$4;c[y]=$5"\t"$6"\t"$7"\t"$8;
			if(a[x] !~ $1":"){ g[x]=g[x]+1};
			a[x]=a[x]"~"$1":"$2"-"$3;
			f[x]=f[x]+1
		}END{
			for (y in b ){
				if (f[b[y]] == 1 ) {
					print d[y],b[y]""a[b[y]],c[y],"100,100,100"
				} else {
					if (f[b[y]] == 2 ) {
						if (g[b[y]] == 1) {
							print d[y],b[y]""a[b[y]],c[y],"0,0,255"
						} else {
							print d[y],b[y]""a[b[y]],c[y],"255,0,0"
						}
					} else {
						if (f[b[y]] >= 3 ) {
							if (g[b[y]] == 1) {
								print d[y],b[y]""a[b[y]],c[y],"0,255,0"
							} else {
								if(g[b[y]] < f[b[y]] && g[b[y]]==2) {
									print d[y],b[y]""a[b[y]],c[y],"255,0,0"
								} else{
									print d[y],b[y]""a[b[y]],c[y],"255,127,0"
								}
							}
						}
					}
				}
			}
		}' | sort -k1,1 -k2,2n > ~{OutputFile}

	>>>

	output {
		File outputFile = OutputFile
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inputNanovar: {
			description: 'Path to the input of NanoVar',
			category: 'Required'
		}
		outputPath: {
			description: 'Path where output will be generated.',
			category: 'Output path/name option'
		}
		name: {
			description: 'Name of the output file. [default: sub(basename(inputNanovar),subString,subStringReplace)]',
			category: 'Output path/name option'
		}
		subString: {
			description: 'Substring to remove to create name file [default: "\\.tsv$"]',
			category: 'Output path/name option'
		}
		subStringReplace: {
			description: 'subString replace by this string [default: "_igv_sorted.bed"]',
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
	}
}



task bedPrimer2woutPrimer {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2021-04-06"
	}

	input {
		File bed

		Int threads = 1
		Int memory = 2400
	}


	command <<<
		awk 'BEGIN{OFS="\t"}{print $1,$7,$8,$4,$5,$6}' ~{bed}
	>>>

	output {
		File bedWoutPrimer = stdout()
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		bed: {
			description: 'Path to the input bed',
			category: 'Required'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
	}
}

task getColumn {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2021-05-10"
	}

	input {
		File inFile

		String ofs = "\\t"
		String fs = "\\t"
		Array[Int] column = [1]
		Boolean uniq = false

		String? reSkip
		String? reKept
		Int? columnSkip
		Int? columnKept


		Int threads = 1
		Int memory = 2400
	}


	command <<<
		awk -v reskip='~{default="\\!." reSkip}' -v rekept='~{default="." reKept}' \
			'BEGIN{FS="~{fs}";OFS="~{ofs}"}{
			if ($~{default="0" columnSkip} ~ reskip) { next };
			if ($~{default="0" columnKept} ~ rekept) { print $~{sep=",$" column}; };

		}' ~{inFile} ~{true="| uniq" false="" uniq}
	>>>

	output {
		Array[String] columns = read_lines(stdout())
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inFile: {
			description: 'Path to the input file',
			category: 'Required'
		}
		ofs: {
			description: 'Output field separator [default: tabulation (\\t)]',
			category: 'Tool option'
		}
		fs: {
			description: 'Field separator [default: tabulation (\\t)]',
			category: 'Tool option'
		}
		column: {
			description: 'Column(s) to get [default: 1]',
			category: 'Tool option'
		}
		reSkip: {
			description: 'Skip lines with this regexp on columnSkip [default: none]',
			category: 'Tool option'
		}
		reKept: {
			description: 'Kept only lines with this regexp on columnKept [default: all]',
			category: 'Tool option'
		}
		columnSkip: {
			description: 'Column where regexp reSkip is tested [default: 0 - i.E. test on full line]',
			category: 'Tool option'
		}
		columnKept: {
			description: 'Column where regexp reKept is tested [default: 0 - i.E. test on full line]',
			category: 'Tool option'
		}
		uniq: {
			description: 'Get uniq value only [default: false]',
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
	}
}

task filterBEDOnName {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2021-05-14"
	}

	input {
		File inBed

		Array[String] names
		Int? nbCol

		Int threads = 1
		Int memory = 2400
	}


	command <<<
		python <<CODE
		retained_regions = ["~{sep='","' names}"]
		nb_col = ~{default="None" nbCol}

		with open("~{inBed}") as FH_in:
			for line in FH_in:
				if line.startswith("browser ") or line.startswith("track ") or line.startswith("#"):
					print(line.rstrip())
				else:
					fields = [field.strip() for field in line.split("\t")]
					if fields[3] in retained_regions:
						if nb_col is not None:
							line = "\t".join(fields[:nb_col])
						print(line.rstrip())
		CODE
	>>>

	output {
		File outputFile = stdout()
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		inBed: {
			description: 'Path to the input file',
			category: 'Required'
		}
		names: {
			description: 'List of names of the retained regions.',
			category: 'Required'
		}
		nbCol: {
			description: 'Number of columns in output.',
			category: 'Tool Option'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
		memory: {
			description: 'Sets the total memory to use (Int in bytes) [default: 2400]',
			category: 'System'
		}
	}
}

task printStringtoFile {
	meta {
		author: "Olivier ARDOUIN"
		email: "o-ardouin(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2021-10-27"
	}

	input {
		String inString
		String outFile

		Boolean Append = false

		Int threads = 1
		Int memory = 2400
	}


	String to = if Append then ">>" else ">"

	command <<<
		set exo pipefail
		if [[ ! -d $(dirname ~{outFile}) ]]; then
			mkdir -p $(dirname ~{outFile})
		fi
		echo "~{inString}" ~{to} ~{outFile}
		echo "----" >> ~{outFile}
	>>>

	output {
		File out = "~{outFile}"
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}
}

task printSoftVersion {
	meta {
		author: "Olivier ARDOUIN"
		email: "o-ardouin(at)chu-montpellier.fr"
		version: "0.0.3"
		date: "2022-08-31"
	}

	input {
		Array[String] Soft
		String outFile

		Boolean Append = false

		Int threads = 1
		Int memory = 2400
	}


	String to = if Append then ">>" else ">"

	command <<<
		set exo pipefail
		if [[ ! -d $(dirname ~{outFile}) ]]; then
			mkdir -p $(dirname ~{outFile})
		fi
		date ~{to} ~{outFile}
		echo -e "~{sep='\n---\n' Soft}" >> ~{outFile}
		echo "----" >> ~{outFile}
	>>>

	output {
		File out = "~{outFile}"
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}
}

task mkDir {
	meta {
		author: "Olivier Ardouin"
		email: "o-ardouin(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2022-08-22"
	}

	input {
		String outputPath = "."

		Int threads = 1
		Int memory = 2400
	}

	command <<<
		set -exo pipefail
		if [[ ! -d "~{outputPath}" ]]; then mkdir -p "~{outputPath}"; fi
	>>>

	output {
		Boolean DirCreated = true
		String output_Path = "~{outputPath}"
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
	}

	parameter_meta {
		outputPath: {
			description: 'Path of the directory to create',
			category: 'Output path/name option'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
	}
}

task rm_files {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2026-07-15"
	}

	input {
		Array[String] files

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "ubuntu:22.04"
	}

	command <<<
		declare -a arr=("~{sep='" "' files}") 
		for f in "${arr[@]}"; do 
			if [ -d ${f} ]; then
				rm -r "${f}"
			else
				rm "${f}"
			fi
		done
	>>>

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		files: {
			description: 'Array of files/directory to remove',
			category: 'Input'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
	}
}

# WARNING
# This task is obsolete since WDL 1.1 specifications.
# Cromwell 92, the first version to support WDL 1.1, has an error with containers (see: https://github.com/broadinstitute/cromwell/issues/7846).
# Therefore, we must use a previous version of Cromwell, which does not support WDL 1.1 specifications.
task suffixArray {
	meta {
		author: "Charles VAN GOETHEM"
		email: "c-vangoethem(at)chu-montpellier.fr"
		version: "0.0.2"
		date: "2026-08-10"
	}

	input {
		Array[String] array
        String suffix

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "gatk4:4.6.1.0"
	}


	command <<<

		readarray -d '' KNOWNSITES < <(jq -j '.[] | . + "\u0000"' ~{write_json(array)})

		for knownsite in "${KNOWNSITES[@]}"; do
			echo $knownsite"~{suffix}"
		done
	>>>

	output {
		Array[String] array_suffix = read_lines(stdout())
	}

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	parameter_meta {
		array: {
			description: 'Array of string',
			category: 'Input'
		}
		suffix: {
			description: 'Suffix to add to all element of the array',
			category: 'Input'
		}
		threads: {
			description: 'Sets the number of threads [default: 1]',
			category: 'System'
		}
	}
}

task covReport {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "java"
		String covReportDir
		String covReportJar = "CovReport2.jar"
		String xvfbArgs = "-a"  # Required otherwise 'xvfb-run' error

		String genomeVersion
		File geneFile
		File bam
		File bamIndex

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(sam|bam|cram)$"
		String subStringReplace = ""
		String suffix = "_covreport.pdf"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "covReport:2"
	}

	File refSeqFile = "~{covReportDir}/RefSeqExons/RefSeqExon_~{genomeVersion}.only_NM.20.txt"
	String? baseName = if defined(name) then name else sub(basename(bam),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		xvfb-run ~{xvfbArgs} "~{path_exe}" -jar "~{covReportDir}/~{covReportJar}" \
			-i "~{bam}" \
			-r "~{refSeqFile}" \
			-g "~{geneFile}" \
			-p "~{baseName}" \
			-d "~{outputPath}/~{subdir}/" \
			-f "~{baseName}~{suffix}" \
			-comments "Exons are assessed including 20bp surrounding the coding sequence based on file ~{geneFile}"

	>>>

	runtime {
		cpu: threads
		requested_memory_mb_per_core: memory
		container: "~{apptainer_img}"
	}

	output {
		File? outputFile = "~{OutputFile}"  # covreport output file is optional
	}
}

task multiQC {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "multiqc"

		String? inputPath
		Array[File]? inputFiles
		Boolean overwriteExisting = false  # WARN: MobiDL v1 use 'true' here
		File? configFile  # If provided, run ONLY 'custom' metrix
		Array[File]? tasksOut  # To force exec after given tasks

		String outputPath  = "."
		String subdir = ""
		String name = "report"  # Name of multiqc report
		String suffix = "_multiqc"  # WARN: WithOUT extension here

		Int threads = 1
		Int memory = 16000
		String apptainer_img = "multiqc:1.15"
	}

	String OutputFile = "~{outputPath}/~{subdir}/~{name}~{suffix}.html"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		"~{path_exe}" \
			~{"--module custom_content --config " + configFile} \
			~{true="--force" false="" overwriteExisting} \
			--filename "~{name}~{suffix}" \
			--outdir "~{outputPath}/" \
			~{sep=" " inputFiles} \
			~{inputPath + "/"}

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

task anacoreUtilsMergeVCFCallers {
	meta {
		author: "David BAUX"
		email: "d-baux(at)chu-montpellier.fr"
		version: "0.0.1"
		date: "2023-09-04"
	}
	input {
		String path_exe = "anacoreUtilsMergeVCFCallersMobiDL.py"

		Array[File] vcfS
		Array[String] callerS = ["HaplotypeCaller", "DeepVariant"]

		String outputPath = "."
		String subdir = ""
		String? name
		String subString = "\\.(vcf|bcf)(\\.gz)?$"
		String subStringReplace = ""
		String suffix = ".merged.vcf"

		Int threads = 1
		Int memory = 2400
		String apptainer_img = "anacore-utils:3.6.0"
	}

	String? baseName = if defined(name) then name else sub(basename(vcfS[0]),subString,subStringReplace)
	String OutputFile = "~{outputPath}/~{subdir}/~{baseName}~{suffix}"

	command <<<

		if [[ ! -d $(dirname "~{OutputFile}") ]]; then
			mkdir -p $(dirname "~{OutputFile}")
		fi

		python "~{path_exe}" \
			-c ~{sep=' ' callerS} \
			-i ~{sep=' ' vcfS} \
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
