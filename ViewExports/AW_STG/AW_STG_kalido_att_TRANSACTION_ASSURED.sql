
CREATE VIEW kalido.att_TRANSACTION_ASSURED
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    edw_staging.genius.Company
where TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    EDW_Staging..STG_CBE_Company_premium
where TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    [EDW_Staging].[FGEN].[Company] WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    [EDW_Staging].websure.[Company] WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    [EDW_Staging].premium_hk.[Company] WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    EDW_Staging.Dragon.Company
			where TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    AW_STG.steadfast.assureds WITH (NOLOCK)
UNION
	--Vault
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    [EDW_Staging].Vault.[Company] WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    EDW_Staging.premium_sg.Company WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'
UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    EDW_Staging.premium_lb.Company WITH (NOLOCK)
	WHERE TransactionAssuredFlag='Y'

UNION

	SELECT
		CompanyCode	COLLATE DATABASE_DEFAULT AS		be_cd,
		CompanyName	COLLATE DATABASE_DEFAULT AS		be_name,
		LegalName	COLLATE DATABASE_DEFAULT AS		TRX_ASSURED_LEGAL_NAME
	FROM
		edw_staging.openbox.Company
	WHERE
		TransactionAssuredFlag='Y'

UNION
    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name,
			LegalName as TRX_ASSURED_LEGAL_NAME
    FROM    EDW_Staging.premium_au.company
where TransactionAssuredFlag='Y'


