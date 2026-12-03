
CREATE VIEW [dbo].[claim_event]
 AS
    /**********************************************************************************
	**		Name:	dbo.claim_event
	**		Desc:	A view to UNION ALL source system's claim_event data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		03/28/2012		Jeff Devine		A view to UNION ALL source system's claim_event data
	**
	**		
	**********************************************************************************/

	SELECT  
		claim_event_mapping_key ,
		source_key ,
		external_key ,
		event_code ,
		event_description ,
		hash_value
    FROM    
		openbox_insight.stage_claim_event (NOLOCK)
    


