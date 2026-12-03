
CREATE VIEW kalido.att_TXN_BRCH
AS

    SELECT  TRX_BRANCH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            TRX_BRANCH_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.TransactionBranch

	UNION

	----Dragon - 11/05/2018 - Chris M
	
    SELECT  TRXBRANCHCD COLLATE DATABASE_DEFAULT AS be_cd ,
            TRXBRANCHNAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.TRANSBRANCH WITH (NOLOCK)
	
	UNION

	--Vault
	
    SELECT  TRX_BRANCH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            TRX_BRANCH_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.TransactionBranch WITH (NOLOCK)
    
-- Vladimir Savchuk 2022/09/28 Added for openbox
  UNION
  SELECT
    TRX_BRANCH_CD COLLATE DATABASE_DEFAULT AS be_cd,
    TRX_BRANCH_NAME COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.TransactionBranch
  WHERE TRX_BRANCH_CD NOT IN (SELECT TRX_BRANCH_CD FROM edw_staging.genius.TransactionBranch) -- This avoids unecessary Uppercasing in common dimensions
  UNION

	--Websure - 15/02/2023 - RMG - Adding Manchester branch
    SELECT DISTINCT EDW_BRCH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            EDW_BRCH_NAME COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.Branch WITH (NOLOCK)


