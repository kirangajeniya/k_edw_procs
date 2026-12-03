
CREATE VIEW kalido.att_TXN_TYPE
AS


    SELECT  TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.TransactionType
	
	UNION
	
	SELECT  TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.TransactionType 
	 
	 UNION

    SELECT  TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.TransactionType
	
	  UNION

    SELECT  TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.TransactionType

-- Vladimir Savchuk 2022/09/23 Added for Openbox
  UNION	
  SELECT
    TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd,
    TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.TransactionType

	UNION
	
	SELECT  TransactionTypeCode COLLATE DATABASE_DEFAULT AS be_cd ,
            TransactionTypeName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_sg.TransactionType
    

