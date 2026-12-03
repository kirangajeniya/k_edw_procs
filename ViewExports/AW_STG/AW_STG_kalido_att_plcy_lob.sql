
CREATE VIEW kalido.att_plcy_lob
AS

    SELECT  LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd ,
            LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.LineOfBusiness

		UNION

    SELECT  LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd ,
            LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.LINEOFBUSINESS 

		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.websure.LINEOFBUSINESS
		   
		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.Dragon.LINEOFBUSINESS 		

	--Vault
		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.Vault.LINEOFBUSINESS   
		   
		UNION
		--premium sg, lb and hk codes
		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.premium_sg.lineofbusiness   

-- Vladimir Savchuk 2022/09/27 Added for Openbox
	UNION
	SELECT
		LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd,
		LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.LineOfBusiness
	WHERE LineOfBusinessCode NOT IN (SELECT LineOfBusinessCode FROM edw_staging.genius.LineOfBusiness) -- This avoids unecessary Uppercasing in common dimensions

		UNION

		SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.premium_au.lineofbusiness   

