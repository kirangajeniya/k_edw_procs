
CREATE  VIEW openbox_insight.[raw_ceded_department]
  AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_ceded_department
	**		Desc:	A view to union all source system's department data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's department data
	**
	**		
	**********************************************************************************/

SELECT  r3_n_omr ,
        src.lSubDivisionKey AS lSubdivisionKey,
        department_mapping_key
FROM    AW_SRC.openbox_insight.r3_4_stats a  (NOLOCK)
        JOIN AW_SRC.openbox_insight.SubDivision src  (NOLOCK) ON src.sCode = a.r3_c_stcode1
        LEFT JOIN INSIGHT.mapping.departments d  (NOLOCK) ON src.lSubDivisionKey = d.external_key
WHERE   1 = 1
        AND a.r3_q_st_cd = '40' --- User Entered Stats
        AND a.r3_n_st_seq = 2
    


