

CREATE VIEW kalido.att_TRANSACTION_BROKER
AS

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    edw_staging.genius.Company
    WHERE   TransactionBrokerFlag = 'Y'

    UNION

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    EDW_Staging..STG_CBE_Company_Premium
    WHERE   TransactionBrokerFlag = 'Y'   

	/**UNION

	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    [EDW_Staging].[FGEN].[Company] WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'**/

	UNION

	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    [EDW_Staging].websure.[Company] WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'
	
	UNION

	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    [EDW_Staging].premium_hk.[Company] WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'

	UNION

	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    EDW_Staging.dragon.Company
    WHERE   TransactionBrokerFlag = 'Y'
	
	UNION

	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    [EDW_Staging].Vault.[Company] WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'
	UNION
	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    EDW_Staging.premium_sg.Company WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'
	UNION
	SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    EDW_Staging.premium_lb.Company WITH (NOLOCK)
    WHERE   TransactionBrokerFlag = 'Y'

UNION

	SELECT
		CompanyCode	COLLATE DATABASE_DEFAULT AS		be_cd,
		CompanyName	COLLATE DATABASE_DEFAULT AS		be_name,
		NULL								 AS		TRANSACTION_BROKER_LEGAL_
	FROM
		edw_staging.openbox.Company
	WHERE
		TransactionBrokerFlag = 'Y'
		
    UNION

    SELECT  CompanyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CompanyName COLLATE DATABASE_DEFAULT AS be_name ,
            NULL AS TRANSACTION_BROKER_LEGAL_
    FROM    EDW_Staging.premium_au.company
    WHERE   TransactionBrokerFlag = 'Y'   


