
CREATE VIEW [kalido].[att_TRANSACTION_INSURER]
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    DM_DataStandard.dbo.STG_INSURER
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    EDW_Staging..STG_CBE_Company_premium
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    [EDW_Staging].[FGEN].[Company] WITH (NOLOCK)
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    [EDW_Staging].websure.[Company] WITH (NOLOCK)
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    [EDW_Staging].premium_hk.[Company] WITH (NOLOCK)
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    [EDW_Staging].premium_sg.[Company] WITH (NOLOCK)
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    [EDW_Staging].premium_lb.[Company] WITH (NOLOCK)
    WHERE TransactionInsurerFlag='Y'
	UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			NULL AS TRX_ASSURER_LEGAL_NAME
    FROM    EDW_Staging.premium_au.[Company]
    WHERE TransactionInsurerFlag='Y'
	    

