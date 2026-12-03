
CREATE VIEW openbox_insight.[raw_ceded_broker]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_ceded_broker
	**		Desc:	A view to union all source system's broker data
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/12/2011		Neil Reilly		A view to union all source system's broker data
	**
	**		
	**********************************************************************************/


SELECT  c.sBrokerCode ,
        p.i1_c_prt_cd1 ,
        p.i1_c_obxprt ,
        c.lContactKey AS external_broker_mapping_key
FROM    AW_SRC.openbox_insight.i1_1_partner p ( NOLOCK )
        JOIN AW_SRC.openbox_insight.Contact c ( NOLOCK ) ON c.sBrokerCode = p.i1_c_prt_cd1
    


