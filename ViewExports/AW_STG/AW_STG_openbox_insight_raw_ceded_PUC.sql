
CREATE  VIEW openbox_insight.[raw_ceded_PUC]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_ceded_PUC
	**		Desc:	A view to union all source system's PUC data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's PUC data
	**
	**		
	**********************************************************************************/


SELECT  p.PUC_mapping_key ,
        src.lTypeOfOccupancyKey ,
        a.r3_n_omr
FROM    AW_SRC.openbox_insight.r3_4_stats a ( NOLOCK )
        JOIN AW_SRC.openbox_insight.TypeOfOccupancy src ( NOLOCK ) ON src.sOccupancyCode = a.r3_c_stcode1
        LEFT JOIN INSIGHT.mapping.pucs p ( NOLOCK ) ON src.lTypeOfOccupancyKey = p.external_key
WHERE   1 = 1
        AND a.r3_q_st_cd = '40' --- User Entered Stats
        AND a.r3_n_st_seq = 4
    


