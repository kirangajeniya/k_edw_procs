
CREATE VIEW [dbo].[filcode_4]
  AS
    /**********************************************************************************
	**		Name:	dbo.filcode_4
	**		Desc:	A view to UNION ALL source system's filcode_4 data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's filcode_4 data
	**
	**		
	**********************************************************************************/

SELECT  filcode_4_mapping_key ,
        external_key ,
        filcode_4_code ,
        filcode_4_name ,
        source_key ,
        hash_value FROM openbox_insight.stage_filcode_4 (NOLOCK)
    


