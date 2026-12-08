# edw_sql

## Regular Development

![Developer workflow](.github/documentation/images/developer_workflow.png)

1.	The default branch for the repo will be changed from master to main.
2.	Developers create feature branches from main. A pull request with two approvals and an approved CCB is required to merge a branch to main.
3.	Feature branches should be named using the pattern below

  **feature/[Jira ticket number]_[username]_description_of_changes**

  **feature/EDW-123_kebroderick_update_insight_policy_load_package**

4.	After merge these changes will be deployed to UAT, and deployed to production in the next scheduled release.

5. **If code is not ready for deployment to production, it should not be merged to main. Keep feature branches up to date by pulling main and frequently merging into the feature branch.**

## Hotfix Development

1.	The default branch for the repo will be changed from master to main.
2.	Developers create hotfix branches from main. A pull request with two approvals and an approved CCB is required to merge a branch to main.
3.	Hotfix branches should be named using the pattern below

    **hotfix/[Jira ticket number]_[username]_description_of_changes**

    **hotfix/EDW-123_kebroderick_update_insight_policy_load_package**

4.	The git commit comment should contain '#HOTFIX#' to indicate this is a hotfix.
5.	![git commit -m "DBA-610: Example hotfix comment #HOTFIX#"](.github/documentation/images/developer_hotfix_comment_1.png)


6.	**The hotfix pull request should include '#HOTFIX#' in the title to indicate that it is a hotfix and can be deployed immediately on merge to main.**
![Hotfix PR title](.github/documentation/images/developer_hotfix_comment_2.png)



7.	After merge  to main these changes will be deployed to UAT and Production, and deployed to production in the next scheduled release. Hotfix changes must be re-runnable with no detrimental effects.
8.	**If code is not ready for deployment to production, it should NOT be merged to main.**
9.  **Keep feature branches up to date by pulling main and frequently merging into the feature branch.**

## Catalog Deployments
1.	The workflow will deploy packages to the SQL Server SSIS catalog on KAL-TEST and KAL-PROD.
2.	To indicate that a change should be deployed to the catalog, add a record to the file edw_ssis/.ci/actions_scripts/deploy.catalog.projects.csv
**N.B. A package still needs to be updated to be seen as a change, simply adding a record to deploy.catalog.projects.csv will not force a catalog deployment.
This file simply indicates to the deployment workflow that if it finds a changed file included in this CSV it should try to deploy to an existing catalog project.**

3.	Feature and hotfix changes that include catalog deployments should be dealt with exactly as other features and hotfixes.
4.	This is a CSV file and records should be added in the format <file location>, <catalog location>, e.g.

![Catalog Deployment](.github/documentation/images/catalog_deploy.png)
