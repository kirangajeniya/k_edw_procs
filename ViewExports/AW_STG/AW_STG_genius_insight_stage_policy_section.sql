
CREATE VIEW [genius_insight].[stage_policy_section]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].stage_section
	**		Desc:	A view for Genius source system's section data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/30/2012		Simon Assender	A view for Genius source system's section data
	**
	**		
	**********************************************************************************/

WITH    genius_keyed_policy_sections
          AS ( SELECT   CAST(CAST(ZUSK.SKMANU AS VARCHAR(10))
                        + CAST(ZUSK.SKMASE AS VARCHAR(10)) AS BIGINT) AS external_policy_key ,
                        CAST(CAST(ZUSK.SKMANU AS VARCHAR(10))
                        + CAST(ZUSK.SKMASE AS VARCHAR(10))
                        + CAST(ZUSK.SKRKRS AS VARCHAR(10)) AS BIGINT) AS external_section_key ,
						--CAST(CAST(ZUSK.SKMANU AS VARCHAR(10)) + CAST(ZUSK.SKMASE AS VARCHAR(10)) + CAST(ZUSK.SKRKRS AS VARCHAR(10)) AS BIGINT) AS external_original_section_key ,
                        CAST(NULL AS BIGINT) AS external_original_section_key ,
                        ZUSK.SKSKTL AS section_name ,
                        CASE ZUSK.SKSKMS
                          WHEN 0 THEN 'Previous'
                          WHEN 1 THEN 'Current'
                          WHEN 2 THEN 'Cancelled'
                        END AS external_status_code ,
                        CAST(CAST(ZUSK.SKMANU AS VARCHAR(10))
                        + CAST(ZUSK.SKMASE AS VARCHAR(10))
                        + CAST(ZUSK.SKRKRS AS VARCHAR(10)) AS BIGINT) AS section_reference ,
                        CAST(AW_STG.dbo.century_date_format_to_date(ZUSK.SKSKDS) AS DATE) AS section_start_date ,
                        ZUSK.SKRECD AS external_section_type_code
               FROM     AW_SRC.[genius_insight].ZUSKDF00_Section ZUSK                        
             )
    SELECT  ISNULL(policy_section_key, ROW_NUMBER() OVER ( ORDER BY row_key )) AS policy_section_key ,
            external_key ,
            policy_section_name ,
            policy_section_reference ,
            external_original_section_key ,
            source_key ,
            policy_key ,
            policy_mapping_key ,
            policy_section_status_mapping_key ,
            policy_section_start_date ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             +CAST(external_key AS VARCHAR(20)))),
                      3, 32) AS hash_value
    FROM    ( SELECT    d.policy_section_key ,
                        ISNULL(p.policy_key, -2) AS policy_key ,	-- -2 this should only occur when the policy hasnt been mapped yet
                        ISNULL(p.policy_mapping_key, -2) AS policy_mapping_key ,  -- there shouldnt be any unknown values
                        external_section_key AS external_key ,
                        external_section_key AS row_key ,
                        CAST(ps.section_name AS VARCHAR(100)) AS policy_section_name ,
                        CAST(ps.section_reference AS VARCHAR(12)) AS policy_section_reference ,
                        ps.external_original_section_key ,
                        ps.section_start_date AS policy_section_start_date ,
                        st.section_status_mapping_key AS policy_section_status_mapping_key ,
                        s.source_key
              FROM      genius_keyed_policy_sections ps
                        CROSS JOIN (SELECT top 1 source_key from INSIGHT..sources s WHERE source_name = 'GENIUS') s
                        LEFT JOIN INSIGHT.mapping.policies p ON ps.external_policy_key = p.external_key
                                                              AND p.source_key = s.source_key
                                                              AND p.end_day_key IS NULL
                        LEFT JOIN INSIGHT.mapping.section_statuses st ON st.section_status_name = ps.external_status_code
                                                              AND st.source_key = s.source_key
                        LEFT JOIN INSIGHT.mapping.policy_sections d ON ps.external_section_key = d.external_key
                                                              AND d.source_key = s.source_key
                                                              AND d.end_day_key IS NULL
            ) source_data

