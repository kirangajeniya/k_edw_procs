# edw_sql

## Release Engineer - Release Orchestration

1. To stage a regular release, analogous to creating the release branch in the existing process, a release tag should be created on the main branch using the current tagging format.  
    * Execute the Github action "Tag repo for release"
![Tag the repository](documentation/images/tag.png)


2. Following the CCB meeting the release engineer executes the release process
    * Execute the Github action "Deploy to uat|prd from latest tags", setting the deploy environment as required.
![Deploy from tags](documentation/images/release.png)

## Workflows edw_sql

1. deploy_to_staging.yaml
    * Executed when a feature or hotfix branch is pushed. Diffs the feature or hotfix branch against main and deploys changed files to UAT.

2. main.yaml
    * Executed when main is pushed after a feature or hotfix branch is merged to main. Deploys changed files (last commit) to UAT.

3. tag_release.yaml
    * Manual action
    * Tags the repo with an incremented tag in the format vYYYY.MM.DD.C (where C is an incrementing counter for release on a day), e.g. v2022.02.10.0.

4. deploy.yaml
    * Manual action
    * Checks out last tag from main and diffs against the previous release tag to create a change set.
    * Default deploy is to UAT. Deployment environment can be changed for a production release.

5. deploy_hotfix.yaml
    * On push to master, checks if last commit comment contained the text #HOTFIX# in comment and in PR title.
    * If it did, it deploys the changed files between the last two commits to production.
