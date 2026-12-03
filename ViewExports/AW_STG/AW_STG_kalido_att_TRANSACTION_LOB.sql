
CREATE VIEW kalido.att_TRANSACTION_LOB
AS

    SELECT  LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd ,
            LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.TransactionLineOfBusiness

		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.FGEN.LINEOFBUSINESS 

		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.websure.LINEOFBUSINESS 


		UNION

  	--Dragon - 15/05/2018 - Chris M

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.Dragon.TransactionLINEOFBUSINESS 

		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.VAULT.LINEOFBUSINESS 

		UNION

		--premium SG, LB and HK txn lob codes
		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.premium_sg.transactionlineofbusiness 

-- Vladimir Savchuk 2022/09/28 Added for openbox
	UNION
	SELECT
		LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd,
		LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.TransactionLineOfBusiness
	WHERE LineOfBusinessCode NOT IN (SELECT LineOfBusinessCode FROM EDW_Staging.Genius.TransactionLineOfBusiness) -- This avoids unecessary Uppercasing in common dimensions
	AND LineOfBusinessCode NOT IN (SELECT LineOfBusinessCode FROM EDW_Staging.Dragon.TransactionLineOfBusiness) -- This avoids unecessary Uppercasing in common dimensions

	UNION 
	
	SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
    LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
	FROM EDW_Staging.premium_au.transactionlineofbusiness 


