## Working with code in edw_sql

### Development 

#### Configure your local githooks

Client side hooks prevent packages which were not developed in SSIS/SSDT 2012 or 2017 or later being committed to the repo.

Open a terminal window and change directory to where the edw_ssis_2017 repo is cloned.
Execute the following command: 

```git config core.hooksPath .githooks```

## General development guidelines

1. Master is renamed as main. 
2. Developers create feature and hotfix branches from main. A pull request with two approvals and an approved CCB is required to merge a branch to main. 
3. Feature branches should be named using the pattern below 
    * feature/[Jira ticket number]_[username]_description_of_changes 
    * feature/EDW-123_kebroderick_update_insight_policy_load_proc 
    * After merge these changes will be deployed to UAT, and deployed to production in the next scheduled release. 
 4. If code is not ready for deployment to production, it should not be merged to main. Keep feature branches up to date by pulling maain and frequently merging into the feature branch.

![Feature merges](documentation/images/branch_01.png)

### Hotfix

4. Hotfix branches should be named using the pattern below 
    * hotfix/[Jira ticket number]_[username]_description_of_changes 
    * hotfix/EDW-456_kebroderick_update_insight_policy_load_proc.  
    * The git commit comment should contain '#HOTFIX#' to indicate this is a hotfix.
    * After merge these changes will be deploy to UAT and __the production environment__ and will also be included in the next scheduled regular release. 
    * The hotfix pull request should include '#HOTFIX#' in the title to indicate that it is a hotfix and can be deployed immediately on merge to main.
    *  __Hotfix code shoud be re-runnable__. It will be included in the next regular release so scripts should do no harm if executed more than once.

![Hotfix merges](documentation/images/branch_02.png)

### Regular Release Process 

1. To stage a regular release, analogous to creating the release branch in the existing process, a release tag should be created on the main branch using the current tagging format.  
    * Execute the Github action "Tag repo for release"
![Tag the repository](documentation/images/tag.png)


2. Following the CCB meeting the release engineer executes the release process 
    * Execute the Github action "Deploy to uat|prd from latest tags", setting the deploy environment as required.
![Deploy from tags](documentation/images/release.png)

### Catalog Package Deployments

1. Packages can be existing catalog projects on kal-test and kal-prod.
2. To deploy to catalog, add the repo file path and catalog deployment location to .ci/actions_scripts/deploy.catalog.projects.csv
   e.g. SSIS2012\Power_BI_Source_System_Extracts\Power_BI_Source_System_Extracts\FRG_PL_A_B.dtsx,/SSISDB/Power_BI_Source_System_Extracts/Power_BI_Source_System_Extracts
3. Ensure there are no spaces in the record added to the CSV file.

![Packages in filesystem](documentation/images/catalog_packages_filesystem.png)

![Packages in catalog](documentation/images/catalog_packages_server.png)

### ISPAC Catalog Package Deployments

1. Packages can be existing catalog projects on kal-test and kal-prod from ISPAC file.
2. To deploy to catalog, add the ISPAC file path and catalog deployment location to .ci/actions_scripts/deploy.catalog.projects.csv
   e.g. SSIS2012\EDW2\ssis_sourceextract\etl_dragon_extract\etl_dragon_extract.ispac,/SSISDB/KB_20231102/etl_dragon_extract
3. For an ISPAC deployment the ISPAC file should be seen as a changed file too so that it is discovered by the deployment script and match the entry in the CSV.
4. Ensure there are no spaces in the record added to the CSV file.

## Workflows edw_sql

1. deploy_to_staging.yaml
    * Executed when a feature or hotfix branch is pushed. Diffs the feature or hotfix branch against main and deploys changed files to UAT.

2. main.yaml
    * Executed when main is pushed after a feature or hotfix branch is merged to main. Deploys changed files (last commit) to UAT.

3. tag_release.yaml
    * Manual action
    * Tags the repo with an incremented tag in the format REL_0000000.
    
4. deploy.yaml
    * Manual action
    * Checks out last tag from main and diffs against the previous release tag to create a change set.
    * Default deploy is to UAT. Deployment environment can be changed for a production release.

5. deploy_hotfix.yaml
    * On push to master, checks if last commit comment contained the text #HOTFIX# in comment and in PR title.
    * If it did, it deploys the changed files between the last two commits to production.
