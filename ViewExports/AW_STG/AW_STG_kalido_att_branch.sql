
CREATE VIEW kalido.att_branch
AS

    SELECT  BranchCode COLLATE DATABASE_DEFAULT AS be_cd ,
            BranchName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.BRANCH 
    
	UNION

	--Dragon - 11/05/2018 - Chris M
    SELECT  BRANCHCD COLLATE DATABASE_DEFAULT AS be_cd ,
            BRANCHNAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.Branch WITH (NOLOCK)

	UNION   ---Vault

	    SELECT  BranchCode COLLATE DATABASE_DEFAULT AS be_cd ,
            BranchName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.Branch WITH (NOLOCK)

-- Vladimir Savchuk 2022/09/27 Added for Openbox
  UNION
  SELECT
    BranchCode COLLATE DATABASE_DEFAULT AS be_cd,
    BranchName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.Branch 
  WHERE BranchCode NOT IN (SELECT BranchCode FROM edw_staging.genius.BRANCH ) -- This avoids unecessary Uppercasing in common dimensions
	   
	UNION

	--Websure - 15/02/2023 - RMG - Adding Manchester branch
    SELECT DISTINCT EDW_BRCH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            EDW_BRCH_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.Branch WITH (NOLOCK)



