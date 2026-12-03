
CREATE VIEW [genius_insight].[stage_section_type]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_section_type
	**		Desc:	A view for Genius source system's section_type data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/16/2012		Simon Assender	A view for Genius source system's section_type data
	**
	**		
	**********************************************************************************/


    SELECT  ISNULL(section_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS section_type_mapping_key ,
            external_key ,
            section_type_code,
            section_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1', section_type_code + section_type_name)), 3, 32) AS hash_value
    FROM    ( SELECT    DISTINCT ps.section_type_mapping_key ,
                        NULL AS external_key,
                        NULL AS row_key,
                        CAST(ZHRE.RERECD AS VARCHAR(10)) AS section_type_code,
                        CAST(ZHRE.REREDS AS VARCHAR(100)) AS section_type_name,
	                    s.source_key
              FROM      AW_SRC.[genius_insight].ZHREDF00_SectionType ZHRE
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.section_types ps ON ZHRE.RERECD = ps.external_key AND ps.source_key = s.source_key
              WHERE     s.source_name = 'GENIUS'
            ) source_data 
    


