
CREATE VIEW [tirs_insight].[stage_claim_handler]
AS
    /**********************************************************************************
    *
	*		Name:	tirs_insight.stage_claim_handler
	*		Desc:	A view to of all TIRS claimant data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		05/23/2012		Jef Devine		Initial Version
	*
	*		
	**********************************************************************************/

    SELECT  
        ISNULL(claim_handler_mapping_key, row_number() OVER ( ORDER BY row_key )) AS claim_handler_mapping_key ,
        external_key ,
        source_key ,
        claim_handler_code ,
        full_name ,
        first_name ,
        last_name ,
        title ,
        email ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', 
                ISNULL(claim_handler_code, '') +
                ISNULL(full_name, '') +
                ISNULL(first_name, '') +
                ISNULL(last_name, '') +
                ISNULL(title, '') +
                ISNULL(email, '')
            )), 3, 32) AS hash_value
    FROM ( 
        SELECT
            ch.claim_handler_mapping_key,
            e.employee_key as external_key,
            e.employee_key as row_key,
            s.source_key,
            CAST(e.employee_key as VARCHAR(10)) as claim_handler_code,
            e.full_name,
            e.first_name,
            e.last_name,
            e.sec_title as title,
            e.internet_id as email
        FROM 
            AW_SRC.tirs_insight.sec_users e
        CROSS JOIN 
            (SELECT top 1 source_key from INSIGHT.dbo.sources WHERE source_name = 'TIRS') AS s
        LEFT JOIN 
            INSIGHT.mapping.claim_handlers ch
                ON ch.claim_handler_key = e.employee_key
                AND ch.source_key = s.source_key
        WHERE     
            e.employee_key NOT IN (998,999) -- exclude unknown and system generated
            AND e.sec_examiner_flg in ('E','M')
    ) source_data  
    


