
CREATE VIEW [dbo].[currency] AS

    /**********************************************************************************
	**		Name:	dbo.currency
	**		Desc:	A view to UNION ALL source system's currency data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		Initial Version
	**      	07/05/2012      	Jeff Devine     	Added TIRS
	**		09/08/2012		Simon Assender		Added Genius
	**********************************************************************************/

    SELECT  
        currency_mapping_key ,
        external_key ,
        currency_code ,
        currency_name ,
        iso_currency_key ,
        source_key ,
        hash_value
    FROM    
        openbox_insight.stage_currency (NOLOCK)
    
    UNION ALL
    
    SELECT  
        currency_mapping_key ,
        external_key ,
        currency_code ,
        currency_name ,
        iso_currency_key ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_currency (NOLOCK)
    
    UNION ALL
    
    SELECT  
        currency_mapping_key ,
        external_key ,
        currency_code ,
        currency_name ,
        iso_currency_key ,
        source_key ,
        hash_value
    FROM [genius_insight].[stage_currency] (NOLOCK)



