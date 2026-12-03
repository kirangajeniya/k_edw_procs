
CREATE  VIEW tirs_insight.[stage_claimant]
AS
    /**********************************************************************************
    *
	*		Name:	tirs_insight.stage_claimant
	*		Desc:	A view to of all TIRS claimant data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/23/2012		Jef Devine		Initial Version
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
        SELECT
            c.claimant_mapping_key,
            cl.claimant_key as external_key,
            cl.claimant_key as row_key,
            claimant as legal_name,
            s.source_key,
            CAST(cl.claimant_key as VARCHAR(10)) as claimant_code,
            claimant as claimant_name,
            null as NAIC_mapping_key
        FROM 
            AW_STG.tirs_insight.raw_claimant cl
        CROSS JOIN 
			(SELECT TOP 1 source_key from INSIGHT.dbo.sources WHERE source_name = 'TIRS') AS s
        LEFT JOIN 
            INSIGHT.mapping.claimants c
                ON cl.claimant_key = c.external_key
                AND s.source_key = c.source_key
       ) source_data  
    


