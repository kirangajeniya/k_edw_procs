# DBA-847 Add brackets around file logic

if ( -not (Test-Path -Path Env:BUILD_DIRECTORY) -and -not(Test-Path -Path Env:BUILD_ENVIRONMENT) ) {
	Write-Host "No environment variables set to BUILD_DIRECTORY or BUILD_ENVIRONMENT."
	Write-Host "Checking command line arguments"
	$build_directory=$args[0]
	$build_environment=$args[1]
	$build_mode=$args[2]
	$deploy_diff=$args[3]
} else {
	$build_directory=Get-ChildItem Env:BUILD_DIRECTORY
	$build_environment=Get-ChildItem Env:BUILD_ENVIRONMENT
	$build_mode=Get-ChildItem Env:BUILD_MODE
}

if (!$deploy_diff -and $build_environment -eq "uat") {
	$deploy_diff="commits"
} ElseIf ($build_environment -eq "prd") {
	$deploy_diff="tags"
}

# Default output encoding set to UTF8
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

$environments = @{uat="\\ssis-uat\d$\etl\packages";prd="\\ssis-prd\d$\etl\packages"}
$db_servers = @{uat="dw-uat";prd="dw"}
$catalog_servers = @{uat="ssis-uat";prd="ssis-prd"}
$server = $environments[$build_environment]
$db_server = $db_servers[$build_environment]
$catalog_server = $catalog_servers[$build_environment]
Write-Host "*$server*"

# Test if this is a valid build environment
if (!$server -OR $server -eq '') {
	Write-Host "Not a valid build environment. Please use [dev|uat|prd]"
	exit
}

# Test build mode
$build_modes = 'feature','main'
if ( -not ($build_modes -match $build_mode) ) {
	Write-Host "Build mode: $build_mode"
	Write-Host "Build mode not valid."
	Write-Host "Build mode should be [feature|main]"
	exit
}

# Create a timestamp to use for creating output files
$timestamp = "{0:yyyyMMdd_HHmmss}" -f (Get-Date)
$build_dir="$build_directory\$build_environment\$timestamp" +"_$build_mode"
New-Item -Path "$build_dir" -ItemType "directory"
$output_bat = "$build_dir\build.bat"
$output_log = "$build_dir\build.log"

$deploy_wizard_exe = 'C:\Program Files\Microsoft SQL Server\160\DTS\Binn\ISDeploymentWizard.exe'
if ($env:COMPUTERNAME -eq 'AWNJPEDWSCHED01') {
	$deploy_wizard_exe = 'C:\Program Files (x86)\Microsoft SQL Server\140\DTS\Binn\ISDeploymentWizard.exe'
}

function WriteLog {
    param([string]$type, [string]$outcome, [string]$message)
    "{0},{1},{2},{3},{4},`"{5}`"" -f $("{0:yyyy-MM-dd HH:mm:ss}" -f (Get-Date)),$env:COMPUTERNAME,$env:USERNAME,$type,$outcome,$message | Out-File -Append $output_log
}

function CopyPackages {
    param([string[]]$files)

		WriteLog "INFO" "INFO" "Executing build at $($timestamp)"
		
		$catalog_directories = @()
		Get-Content -Path ".\.ci\actions_scripts\deploy.catalog.projects.csv" | %{			
			if ($_.Split(",")[0].Split(".")[1] -eq "ispac") {
				$path = $_.Split(",")[0].Split("\")
				$project_directory = ""
				if ($path[0] -eq "SSIS2012") {
					$project_directory = "$($path[0])\$($path[1])"
				} else {
					$project_directory = $path[0]
				}
				$catalog_directories += $project_directory
			}
		}
		Write-Host "** CATALOG DIRECTORIES **"
		$catalog_directories | % {
			Write-Host $_
		}
		Write-Host "*************************"

		Write-Host $files.Length
		Write-Host $files
		WriteLog "INFO" "INFO" "Deploying to $server\$file_path..."
		if ($files.Length -gt 0) {
			foreach ($file in $files) {
				WriteLog "INFO" "INFO" "Deploying file $($file)"
				if (($file.length -gt 5 -and ($file.Substring($file.Length - 5) -eq ".dtsx") `
								-or ($file.Substring($file.Length - 4) -eq ".ps1") `
								-or ($file.length -gt 10 -and $file.Substring($file.Length - 10) -eq ".dtsConfig"))) {
					
					$copy_file = 1
					$catalog_directory = ""
					$catalog_directories | % {
						$catalog_directory = $_
						if ($file.StartsWith($catalog_directory)) {
							$copy_file = 0
						}
					}
					
					if ($copy_file -eq 1) {
						$file_path = Split-Path -Path $file
						New-Item -ItemType Directory -Force -Path $build_dir\$file_path
						copy-item $file $build_dir\$file -Recurse -Container -Force

						Write-Host "Deploying $file to $server\$file_path..."
						if ( -not (Test-Path -Path $server\$file_path -PathType Container) ) {
							New-Item -ItemType Directory -Force -Path $server\$file_path
						}
						copy-item $file $server\$file -Recurse -Container
					} elseif ($copy_file -eq 0) {						
						WriteLog "INFO" "INFO" "ISPAC file in CSV with directory root $catalog_directory. Will not deploy $file_path to target filesystem"
					}

				}
			}
		}
}

function CatalogDeployPackages {

	param([string[]]$files)

	$destination_server = $catalog_server
	WriteLog "INFO" "INFO" "Looking for catalog packages to deploy to $($destination_server)..."
	$pwd = pwd

	Foreach ($file in $files) {
	    $file = $file.replace('/','\')
			Write-Host "PWD: $($pwd)"
	    $source_path = "$pwd\$(Split-Path -Path $file)"
			Write-Host "Source Path: $($source_path)"
	    $package = Split-Path -Leaf $file
	    $path = $file.Split("\")
			Get-Content -Path ".\.ci\actions_scripts\deploy.catalog.projects.csv" | % {

				$rec = $_.Split(",")
				if ($rec[0] -eq $file) {
					if ($file.substring($file.length - 5, 5) -eq ".dtsx") {
						$destination_path = $rec[1]

						Write-Host "Deploying file $($file) to $($destination_path)"
						WriteLog "INFO" "INFO" "Deploying file $($file) to $($destination_path)"

						#$params_array = "/Silent:+ /SourceType:`"File`" /ModelType:Package /SourcePath:`"$($source_path)`"  /Packages:`"$($package);`" /DestinationServer:`"$($catalog_server)`"  /DestinationPath:`"$($destination_path)`"" -split '\s+'
						$params_array = "/Silent /ModelType:Package /SourcePath:`"$($source_path.trim())`"  /Packages:`"$($package);`" /DestinationServer:`"$($catalog_server)`"  /DestinationPath:`"$($destination_path.trim())`"" -split '\s+'
						$params = $params_array[0..($params_array.Length-1)]

						Write-Host $deploy_wizard_exe $params
						"`"$deploy_wizard_exe`" $params" | Out-File -append $output_bat
						# & $deploy_wizard_exe $params
						WriteLog "INFO" "INFO" "Deploying file $deploy_wizard_exe $params"
					}

				}
			}
	}
	Write-Host "Executing $output_bat"
	WriteLog "INFO" "INFO" "Executing $output_bat"
	& $output_bat
}

function ValidatePackageFormatVersion {
    param([string[]]$files)

		[string[]]$invaldPackageFormatVersion = @()

    WriteLog "INFO" "INFO" "Validating PackageFormatVersion $($timestamp)"

		Write-Host $files.Length
		Write-Host $files

		if ($files.Length -gt 0) {
			foreach ($file in $files) {
				if ($file.substring($file.length - 5, 5) -eq ".dtsx") {
					$ns = @{ dts = 'www.microsoft.com/SqlServer/Dts' }
					$xpath = '//dts:Property[@dts:Name="PackageFormatVersion"]'
					$PackageFormatVersion = [xml](get-content $file) | Select-Xml $xpath -Namespace $ns | %{$_.Node.'#text'}
					Write-Host $PackageFormatVersion
					if ($PackageFormatVersion -lt 6) {
						$PackageFormatVersion = $PackageFormatVersion + $file
					}
				}
			}
		}

		if ($invaldPackageFormatVersion.Length -gt 0) {
			Write-Host '==================================================================='
			Write-Host 'Packages in this repo MUST be developed on SSIS/SSDT 2012 or higher.'
			Write-Host 'Packages below had a bad version number and cannot be deployed'
			Write-Host 'DEPLOYMENT EXITING, NO FILES DEPLOYED'
			Write-Host '==================================================================='
			Write-Host $invaldPackageFormatVersion
			WriteLog "ERROR" "ERROR" "Invalid PackageFormatVersion discovered in deployment, exiting deployment"
			exit 1
		}

}

function CatalogDeployFromIspac {

	param([string[]]$files)

	$destination_server = $catalog_server
	WriteLog "INFO" "INFO" "Looking for ISPAC files to deploy to $($destination_server)..."
	$pwd = pwd

	Foreach ($file in $files) {
		if ($file.substring($file.length - 6, 6) -eq ".ispac") {
			Write-Host "Found an ISPAC file"
			$file = $file.replace('/','\')
			Write-Host "PWD: $($pwd)"
			$source_path = "$pwd\$file"
			Get-Content -Path ".\.ci\actions_scripts\deploy.catalog.projects.csv" | % {
				$rec = $_.Split(",")
				if ($rec[0] -eq $file) {
					$destination_path = $rec[1]
					
					# Test for existing SSISDB Directory #
					
					$ssis_db_directory = $($destination_path -split "/")[2]
					Write-Host "SSIS_DB_DIRECTORY: $ssis_db_directory"
					
					Copy-Item -Force .ci\template\create_ssisdb_directory_TEMPLATE.sql -Destination .ci\template\create_ssisdb_directory.sql
					$create_ssisdb_directory_sql = ".ci\template\create_ssisdb_directory.sql"
					$pattern = "\#SSISDB_FOLDERNAME\#"
					(Get-Content $create_ssisdb_directory_sql) -replace $pattern, "$ssis_db_directory" | Set-Content $create_ssisdb_directory_sql
					cat $create_ssisdb_directory_sql
					
					$cmd_array = "sqlcmd.exe -b -E -S $catalog_server -d master -i `"$($create_ssisdb_directory_sql)`" " -split '\s+'
					Write-Host $cmd_array
                    $cmd = $cmd_array[0]
                    $params = $cmd_array[1..($cmd_array.Length-1)]
                    Write-Host $(& $cmd $params) #| Out-Null
					
					Remove-Item $create_ssisdb_directory_sql
					
					######################################

					Write-Host "Deploying ISPAC $($file) to $($destination_path)"
					WriteLog "INFO" "INFO" "Deploying file $($file) to $($destination_path)"

					$params_array = "/Silent /ModelType:Project /SourcePath:`"$($source_path)`" /DestinationServer:`"$($catalog_server)`"  /DestinationPath:`"$($destination_path)`"" -split '\s+'
					$params = $params_array[0..($params_array.Length-1)]

					Write-Host $deploy_wizard_exe $params
					"`"$deploy_wizard_exe`" $params" | Out-File -append $output_bat
					WriteLog "INFO" "INFO" "Deploying file $deploy_wizard_exe $params"
		
				}
			}
		}
	}
	Write-Host "Executing $output_bat"
	WriteLog "INFO" "INFO" "Executing $output_bat"
	& $output_bat
}

$git_repo_name = $(Split-Path -Path (Get-Location) -Leaf)
$git_branch = $(git rev-parse --abbrev-ref HEAD)

Write-Host "Current Repo: $git_repo_name"
Write-Host "Current Directory: $(pwd)"
Write-host "Current Branch: $git_branch"
Write-host "Build Mode: $build_mode"
Write-host "Build Environment: $build_environment"
Write-host "Build Directory: $build_directory"

Write-host $output_bat
Write-host $output_log

git checkout main
git pull
git fetch --all --tags

# This executes for hotfix/* and feature/* branch pushes
if ($build_mode -eq "feature") {
	git checkout $git_branch
	git pull
	$diff_cmd = "git diff main... --name-only --diff-filter=d"
	Write-Host $diff_cmd
}

# On a merge to main deploy the latest commit to UAT
if ($build_mode -eq "main" -and $build_environment -eq "uat" -and $deploy_diff -ne "tags") {
	$commits = $(git log --pretty='format:%h %ai %ae %s' -2)
	$diff = "$($commits[1].Split(' ')[0])..$($commits[0].Split(' ')[0])"
	$diff_cmd = "git diff $diff --name-only --diff-filter=d"
	Write-Host $diff_cmd
}

# On an explicit execution of the deploy action deploy the lastest tags diff to UAT
if ($build_mode -eq "main" -and $build_environment -eq "uat" -and $deploy_diff -eq "tags") {
	$latest_tags = $(git for-each-ref --sort=-taggerdate --format '%(tag)' --count=2 refs/tags)
	Write-Host "Latest tags: $latest_tags"
	git checkout $latest_tags[0]
	$diff_cmd = "git diff $($latest_tags[1])...$($latest_tags[0]) --name-only --diff-filter=d"
	Write-Host $diff_cmd
}

# On an explicit execution of the deploy action deploy the lastest tags diff to PRODUCTION
if ($build_mode -eq "main" -and $build_environment -eq "prd") {
	$latest_tags = $(git for-each-ref --sort=-taggerdate --format '%(tag)' --count=2 refs/tags)
	Write-Host "Latest tags: $latest_tags"
	git checkout $latest_tags[0]
	$diff_cmd = "git diff $($latest_tags[1])...$($latest_tags[0]) --name-only --diff-filter=d"
	Write-Host $diff_cmd
}

"REM Current Branch: $git_branch" | Out-File -append $output_bat
"REM Build Mode: $build_mode" | Out-File -append $output_bat
"REM Build Environment: $build_environment" | Out-File -append $output_bat
"REM Build Directory: $build_directory" | Out-File -append $output_bat

$files = Invoke-Expression $diff_cmd

ValidatePackageFormatVersion $files

CopyPackages $files

CatalogDeployFromIspac $files

CatalogDeployPackages $files

if (($build_mode -eq "main"-and $build_environment -eq "prd") -or ($build_mode -eq "main" -and $build_environment -eq "uat" -and $deploy_diff -eq "tags")) {
	$latest_tag = $(git for-each-ref --sort=-taggerdate --format '%(tag)' --count=1 refs/tags)
	$query = "INSERT INTO etl.dbo.github_edw_deployments(repo_name,deployment_tag) values ('$git_repo_name','$latest_tag')"
	$cmd_array = "sqlcmd.exe -b -E -S $db_server -d master -Q" -split '\s+'
	$cmd = $cmd_array[0]
	$params = $cmd_array[1..($cmd_array.Length-1)]
	$params += $query
	Write-Host $(& $cmd $params)
}
