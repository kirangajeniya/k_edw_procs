
CREATE VIEW kalido.att_UW
AS

    SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
    FROM    edw_staging.genius.Underwriter
	/*UNION ALL
	
	SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
    FROM    EDW_Staging.FGEN.Underwriter*/

	UNION ALL
	
	SELECT  u_a_code COLLATE DATABASE_DEFAULT AS be_cd ,
            u_a_name COLLATE DATABASE_DEFAULT AS be_name,
			u_a_first_name COLLATE DATABASE_DEFAULT AS FirstName,
			u_a_last_name COLLATE DATABASE_DEFAULT AS LastName
  FROM    EDW_Staging.websure.u_a 
        
	UNION 
	
    SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
	FROM    EDW_Staging.Dragon.Underwriter

	UNION 
	
    SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
	FROM    EDW_Staging.premium_hk.Underwriter

	UNION ALL
	
	--Vault
	SELECT  u_a_code COLLATE DATABASE_DEFAULT AS be_cd ,
            u_a_name COLLATE DATABASE_DEFAULT AS be_name,
			u_a_first_name COLLATE DATABASE_DEFAULT AS FirstName,
			u_a_last_name COLLATE DATABASE_DEFAULT AS LastName
	FROM    EDW_Staging.Vault.u_a    

	UNION 
	
    SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
	FROM    EDW_Staging.premium_sg.Underwriter WITH(NOLOCK)

	UNION ALL

	SELECT	UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
			UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
	FROM	edw_staging.openbox.Underwriter

	UNION 
	
    SELECT  UnderwriterCode COLLATE DATABASE_DEFAULT AS be_cd ,
            UnderwriterName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
	FROM    EDW_Staging.premium_au.Underwriter WITH(NOLOCK)


