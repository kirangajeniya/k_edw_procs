
CREATE VIEW [dbo].[broker]
AS
    /**********************************************************************************
	**		Name:	dbo.broker
	**		Desc:	A view to UNION ALL source system's broker data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's broker data
	**      06/11/2012      Jeff Devine     Added Genius
	**		16/08/2012		Simon Assender	Corrected view names
	**		
	**********************************************************************************/

    SELECT  
        broker_mapping_key ,
        external_key ,
        source_key ,
        broker_reference ,
        broker_code ,
        broker_name ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        AM_best_rating ,
        annual_revenue ,
        CIF_number ,
        fortune_500 ,
        capital ,
        NIF_number ,
        NAIC_code ,
        hash_value 
    FROM 
        openbox_insight.stage_broker (NOLOCK)
        
    UNION ALL

    SELECT  
        broker_mapping_key ,
        external_key ,
        source_key ,
        broker_reference ,
        broker_code ,
        broker_name ,
        to_be_known_as ,
        DnB_number ,
        address_key ,
        AM_best_rating ,
        annual_revenue ,
        CIF_number ,
        fortune_500 ,
        capital ,
        NIF_number ,
        NAIC_code ,
        hash_value 
    FROM 
        [genius_insight].stage_broker (NOLOCK)
    


