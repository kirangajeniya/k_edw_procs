
CREATE VIEW [genius_insight].[stage_broker]
AS
    /**********************************************************************************
    *
	*		Name:	[genius_insight].stage_broker
	*		Desc:	A view to of all genius broker data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		06/11/2012		Jeff Devine		Initial Version
	*
	*		
	**********************************************************************************/

    SELECT  
        ISNULL(broker_mapping_key, row_number() OVER ( ORDER BY row_key )) AS broker_mapping_key ,
        source_key ,
        external_key ,
        broker_reference ,
        to_be_known_as ,
        broker_code ,
        broker_name ,
        DnB_number ,
        address_key ,
        AM_best_rating ,
        CIF_number ,
        NIF_number ,
        capital ,
        annual_revenue ,
        NULL as NAIC_code ,
        NULL as fortune_500 ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', 
                ISNULL(broker_code, '') +
                ISNULL(broker_name, '')
            )), 3, 32) AS hash_value
    FROM ( 
        SELECT
            b.broker_mapping_key,
            NULL as external_key ,
            NANACD as row_key ,
            s.source_key , 
            NANACD as broker_code ,
            NANANM as broker_reference ,
            NANANM as broker_name ,
            NANANM as to_be_known_as ,
            NULL as DnB_number ,
            NULL as address_key ,
            NULL as AM_best_rating ,
            NULL as CIF_number ,
            NULL as NIF_number ,
            NULL as capital ,
            NULL as annual_revenue ,
            NULL as NAIC_code ,
            NULL as fortune_500
        FROM
            AW_SRC.[genius_insight].ZNNADF00_Name bs
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
            INSIGHT.mapping.brokers b
                 ON b.broker_code = bs.NANACD
                 AND b.source_key = s.source_key
                 
        WHERE
            NANACD IN (
                SELECT DISTINCT MABRNC FROM AW_SRC.[genius_insight].ZUMADF00_Master
            )
            AND s.source_name = 'GENIUS'
    ) source_data    
    


