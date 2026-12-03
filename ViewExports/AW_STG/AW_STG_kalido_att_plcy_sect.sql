
CREATE VIEW [kalido].[att_plcy_sect]
AS
    SELECT  join_PolicyCode		COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            join_SectionCode		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.Dragon.Section
    UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            CAST(2 AS TINYINT) AS source_key
    FROM    edw_staging.genius.Section
    UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging..STG_CBE_Section_premium
    /*UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.FGEN.Section*/

    UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.websure.Section
		UNION ALL
	--Vault
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.Vault.Section
	
	UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.premium_hk.Section AS s
	    UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    AW_STG.steadfast.section
	UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate	COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.premium_sg.Section AS s

	UNION ALL

	SELECT
		PolicyCode			COLLATE DATABASE_DEFAULT	AS PLCY_CD,  -- Note OB is different in that it has SectionCode in this field... We can't do this, it won't work for EDW...
		SectionCode			COLLATE DATABASE_DEFAULT	AS SECT_CD,
		SectionName			COLLATE DATABASE_DEFAULT	AS BE_NAME,
		SectionStatus		COLLATE DATABASE_DEFAULT	AS SECT_STAT,
		SectionType			COLLATE DATABASE_DEFAULT	AS SECT_TYPE,
		SectionStartDate	COLLATE DATABASE_DEFAULT	AS SECT_ST_DT,
		source_key
	FROM
		EDW_Staging.openbox.Section
	
    UNION ALL
    SELECT  PolicyCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS PLCY_CD ,
            SectionCode			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_CD ,
            SectionName			COLLATE SQL_Latin1_General_CP1_CI_AS AS BE_NAME ,
            SectionStatus		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_STAT ,
            SectionType			COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_TYPE ,
            SectionStartDate		COLLATE SQL_Latin1_General_CP1_CI_AS AS SECT_ST_DT ,
            source_key
    FROM    EDW_Staging.premium_au.Section


