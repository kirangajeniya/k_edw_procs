
CREATE VIEW [dbo].[underwriter]
  AS
    /**********************************************************************************
	**		Name:	dbo.underwriter
	**		Desc:	A view to UNION ALL source system's underwriter data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to UNION ALL source system's underwriter data
	**		16/08/2012		Simon Assedner	Added genius
	**		
	**********************************************************************************/

        SELECT  underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                hash_value FROM openbox_insight.stage_underwriter (NOLOCK)

UNION ALL
               
         SELECT  underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                hash_value FROM [genius_insight].stage_underwriter (NOLOCK)
    
UNION ALL
               
         SELECT  underwriter_mapping_key ,
                external_key ,
                source_key ,
                underwriter_name ,
                underwriter_first_name ,
                underwriter_last_name ,
                to_be_known_as ,
                underwriter_code ,
                address_key ,
                hash_value FROM tirs_insight.stage_underwriter (NOLOCK)

