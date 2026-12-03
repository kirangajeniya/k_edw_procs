
CREATE VIEW kalido.att_Reason
AS

    SELECT  ReasonCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ReasonName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.REASON

    UNION
	
	--Dragon
	 SELECT ReasonCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ReasonName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.ReasonCode
	
	UNION 

	--Websure
	 SELECT ReasonCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ReasonName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.websure.Reason

	UNION 

	--Openbox
	 SELECT ReasonCode COLLATE DATABASE_DEFAULT AS be_cd ,
            ReasonName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Openbox.Reason



