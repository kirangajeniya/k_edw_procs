


CREATE VIEW [kalido].[att_ASLOB]
AS


    SELECT  ASLOB COLLATE DATABASE_DEFAULT AS be_cd ,
            ASLOB_Desc COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Genius.ASLOB 
	UNION
		select 
	        ASLOB COLLATE DATABASE_DEFAULT AS be_cd ,
            ASLOB COLLATE DATABASE_DEFAULT AS be_name 
			from [EDW_Staging].[vault].[ASLOB]
    UNION
		SELECT  
			ASLOB COLLATE DATABASE_DEFAULT AS be_cd ,
            ASLOB_Desc COLLATE DATABASE_DEFAULT AS be_name
		FROM    EDW_Staging.Dragon.Aslob

 
  






