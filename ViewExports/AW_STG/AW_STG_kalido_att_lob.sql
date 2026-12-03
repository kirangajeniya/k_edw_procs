
CREATE VIEW kalido.att_lob
AS
	
	SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.Genius.LineOfBusiness
		   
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
		   FROM EDW_Staging.Dragon.LineOfBusiness 

  UNION

	SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.Vault.LINEOFBUSINESS 

  UNION
	--premium SG, LB and HK lob codes
	SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.premium_sg.lineofbusiness

-- Vladimir Savchuk 2022/09/27 Added for Openbox
	UNION
	SELECT
		LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
		LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
	FROM
		EDW_Staging.openbox.LineOfBusiness
	WHERE LineOfBusinessCode NOT IN (SELECT LineOfBusinessCode FROM EDW_Staging.Genius.LineOfBusiness) -- This avoids unecessary Uppercasing in common dimensions
	
  UNION

	SELECT LineOfBusinessCode COLLATE SQL_Latin1_General_CP1_CI_AS AS be_CD,
         LineOfBusinessName COLLATE SQL_Latin1_General_CP1_CI_AS AS be_name
		   FROM EDW_Staging.premium_au.lineofbusiness

