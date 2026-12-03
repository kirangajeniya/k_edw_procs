
CREATE VIEW [dbo].[risk_code]
  AS
    /**********************************************************************************
	**		Name:	dbo.risk_code
	**		Desc:	A view to UNION ALL source system's party_role data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		14/01/2012		Simon Assender	A view to UNION ALL source system's risk_code data
	**
	**		
	**********************************************************************************/

SELECT risk_code_mapping_key ,
       external_key ,
       risk_code ,
       risk_code_name , 
       source_key ,
       hash_value ,
       'OPENBOX' AS source_system
    FROM    openbox_insight.stage_risk_code (NOLOCK)

