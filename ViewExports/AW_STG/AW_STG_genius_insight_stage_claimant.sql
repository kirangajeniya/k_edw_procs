
CREATE VIEW [genius_insight].[stage_claimant]
AS
    /**********************************************************************************
    *
	*		Name:	[genius_insight].stage_claimant
	*		Desc:	A view to of all Genius claimant data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		06/05/2012		Jeff Devine		Initial Version
	*
	*		
	**********************************************************************************/

    SELECT  
        ISNULL(claimant_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claimant_mapping_key ,
        external_key ,
        source_key ,
        legal_name ,
        claimant_code ,
        claimant_name ,
        NAIC_mapping_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', claimant_code + claimant_name )), 3, 32) AS hash_value
    FROM (
		SELECT DISTINCT
			c.claimant_mapping_key,
			NULL as external_key, 	
			cl.FAFACC as row_key,
			na.NANANM as legal_name,
            s.source_key,
            cl.FAFACC as claimant_code,
            na.NANANM as claimant_name,
            null as NAIC_mapping_key
		FROM  
			AW_SRC.[genius_insight].ZKFADF00_ClaimMaster cl 
		INNER JOIN
			AW_SRC.[genius_insight].ZNNADF00_Name na 
				ON cl.FAFACC = na.NANACD 

        CROSS JOIN (SELECT top 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'GENIUS') AS s 
        LEFT JOIN 
            INSIGHT.mapping.claimants c
                ON cl.FAFACC = c.claimant_code
                AND s.source_key = c.source_key
    ) source_data
    


