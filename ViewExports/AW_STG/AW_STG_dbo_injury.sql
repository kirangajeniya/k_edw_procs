
CREATE VIEW [dbo].[injury]
  AS
    /**********************************************************************************
    *
	*		Name:	dbo.injury
	*		Desc:	A view to UNION ALL source system's injury data
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*       05/25/2012      Jeff Devine     Inital Version
	*
	*		
	**********************************************************************************/

    SELECT  
        injury_mapping_key ,
        external_key ,
        injury_code ,
        injury_name ,
        source_key ,
        hash_value
    FROM    
        tirs_insight.stage_injury (NOLOCK)
    


