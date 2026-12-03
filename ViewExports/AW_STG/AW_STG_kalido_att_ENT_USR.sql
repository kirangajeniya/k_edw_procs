
CREATE VIEW kalido.att_ENT_USR
AS

    SELECT  LTRIM(RTRIM(ENT_USR_CD)) COLLATE DATABASE_DEFAULT AS be_cd ,
            LTRIM(RTRIM(ENT_USR_NAME)) COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.EntryUser
	
	UNION ALL
	
	--Firstgen Entry User Codes--
	SELECT  LTRIM(RTRIM(EntryUserCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            LTRIM(RTRIM(EntryUserName)) COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.EntryUser

	UNION ALL
	
	--Websure Entry User Codes--
	SELECT  LTRIM(RTRIM(EntryUserCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            LTRIM(RTRIM(EntryUserName)) COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.EntryUser


	   	UNION ALL
	------Vault Source added--------
	
	
	SELECT  LTRIM(RTRIM(EntryUserCode)) COLLATE DATABASE_DEFAULT AS be_cd ,
            LTRIM(RTRIM(EntryUserName)) COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.EntryUser;  
 

