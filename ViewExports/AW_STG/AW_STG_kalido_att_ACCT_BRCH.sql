--SELECT * FROM aw_stg.kalido.att_ACCT_BRCH

CREATE VIEW kalido.att_ACCT_BRCH
AS

    SELECT  distinct t1.ACCT_BRANCH_CD COLLATE DATABASE_DEFAULT AS be_cd ,
            case when t1.ACCT_BRANCH_CD  = 'SWSBDA' then 'AWAC Bermuda Branch'
				 when t1.ACCT_BRANCH_CD  = 'SWITZER' then 'AWAC Switzerland'
				 when t1.ACCT_BRANCH_CD  = 'SNGPOR' then 'AWAC Singapore'
				 when xx.TRX_BRANCH_NAME IS null then t1.ACCT_BRANCH_NAME 
                 else xx.TRX_BRANCH_NAME 
			 end  COLLATE DATABASE_DEFAULT AS be_name
    from (
			select * from edw_staging.genius.AccountBranch
			union
			select * from edw_staging.genius.TransactionBranch
			union
			select * from EDW_Staging.Dragon.TRANSBRANCH
			union -- Vladimir Savchuk 2022/09/28 Added for openbox
			select 
				TRX_BRANCH_CD,
				TRX_BRANCH_NAME
			from EDW_Staging.openbox.TransactionBranch 
			where TRX_BRANCH_CD NOT IN (select ACCT_BRANCH_CD from edw_staging.genius.AccountBranch) -- This avoids unecessary Uppercasing in common dimensions
      union
      select DISTINCT EDW_BRCH_CD AS ACCT_BRANCH_CD, EDW_BRCH_NAME AS ACCT_BRANCH_NAME from edw_staging.websure.Branch
			) t1
		left outer join edw_staging.genius.TransactionBranch xx
		on xx.TRX_BRANCH_CD = t1.ACCT_BRANCH_CD
		where ACCT_BRANCH_CD <> ''
	

