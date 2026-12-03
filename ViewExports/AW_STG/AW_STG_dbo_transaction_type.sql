
CREATE VIEW [dbo].[transaction_type]
  AS
    /**********************************************************************************
	**		Name:	dbo.transaction_type
	**		Desc:	A view to UNION ALL source system's transaction types
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		Inital version
	**      07/03/2012      Jeff Devine     Added TIRS (for claim data)
	**		16/08/2012		Simon Assender	Added Genius
	**		
	**********************************************************************************/

    SELECT  
        transaction_type_mapping_key ,
		external_group,
        external_key ,
        transaction_type_code ,
        transaction_type_name ,
        source_key ,
        hash_value
    FROM
        openbox_insight.stage_transaction_type (NOLOCK)
    
    UNION ALL
    
    SELECT  
        transaction_type_mapping_key ,
		external_group,
        external_key ,
        transaction_type_code ,
        transaction_type_name ,
        source_key ,
        hash_value
    FROM
        tirs_insight.stage_transaction_type (NOLOCK)
    
        UNION ALL
    
    SELECT  
        transaction_type_mapping_key ,
		external_group,
        external_key ,
        transaction_type_code ,
        transaction_type_name ,
        source_key ,
        hash_value
    FROM
        [genius_insight].stage_transaction_type (NOLOCK)
    


