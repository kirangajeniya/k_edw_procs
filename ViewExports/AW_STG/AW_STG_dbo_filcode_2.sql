
CREATE VIEW [dbo].[filcode_2]
  AS
    /**********************************************************************************
	**		Name:	dbo.filcode_2
	**		Desc:	A view to UNION ALL source system's filcode_2 data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's filcode_2 data
	**
	**		
	**********************************************************************************/

SELECT  filcode_2_mapping_key ,
        external_key ,
        filcode_2_code ,
        filcode_2_name ,
        source_key ,
        hash_value FROM openbox_insight.stage_filcode_2 (NOLOCK)
    


