/*****************************************************************************
	**		Name:	kalido.att_SECT
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**									   Initial version.
    **      2023-11-02   SnGaikwad         SD-258128 Added SectionCode and SectionName From table EDW_Staging.Dragon.PRODUCTGROUP. 
	**      2023-11-07   SnGaikwad         SD-258128 Updated code. Tom supplied needed code.
    **
	******************************************************************************/
CREATE VIEW [kalido].[att_SECT]
AS


    SELECT  SectionCode COLLATE DATABASE_DEFAULT AS be_cd ,
            SectionName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.PRODUCTGROUP 
	
	UNION

	SELECT	LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd ,
			LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
	FROM	EDW_Staging.FGEN.lineofbusiness

	UNION

	SELECT	LineOfBusinessCode COLLATE DATABASE_DEFAULT AS be_cd ,
			LineOfBusinessName COLLATE DATABASE_DEFAULT AS be_name
	FROM	EDW_Staging.vault.lineofbusiness

-- Vladimir Savchuk - 2022-22-09 - added for Openbox 
	UNION
	SELECT
		SectionCode COLLATE DATABASE_DEFAULT AS be_cd ,
		SectionName COLLATE DATABASE_DEFAULT AS be_name
	FROM
		EDW_Staging.openbox.ProductGroup
	WHERE SectionCode NOT IN (SELECT SectionCode FROM edw_staging.genius.PRODUCTGROUP) -- This avoids unecessary Uppercasing in common dimensions
	UNION 
	
	SELECT  SectionCode COLLATE DATABASE_DEFAULT AS be_cd ,
			SectionName COLLATE DATABASE_DEFAULT AS be_name 
	FROM    EDW_Staging.Dragon.PRODUCTGROUP 


