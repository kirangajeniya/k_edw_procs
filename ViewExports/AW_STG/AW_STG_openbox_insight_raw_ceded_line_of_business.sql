
CREATE  VIEW openbox_insight.[raw_ceded_line_of_business]
  AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_ceded_line_of_business
	**		Desc:	A view to union all source system's line of business data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's line of business data
	**
	**		
	**********************************************************************************/

SELECT  r3_n_omr ,
        src.lTypeOfSectionKey
FROM    AW_SRC.openbox_insight.r3_4_stats a (NOLOCK)
        JOIN AW_SRC.openbox_insight.TypeOfSection src (NOLOCK) ON src.sCode = a.r3_c_stcode1
WHERE   1 = 1
        AND a.r3_q_st_cd = '40' --- User Entered Stats
        AND a.r3_n_st_seq = 3
    


