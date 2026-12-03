
CREATE  VIEW openbox_insight.[raw_claim]
AS

/**********************************************************************************
**		Name:	openbox_insight.raw_claim
**		Desc:	Used as the source for the lloyds claim etl.
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		18/08/2011		Neil Reilly		A view to present the lloyds claim 
**										data as it appears in the source tables.
**		03/28/2012		Jeff Devine		Refactor 
**		
**********************************************************************************/


 SELECT CL.lClaimKey ,
        CL.lPolicyKey ,
        CL.lPolicySectionKey ,
        CL.sClaimReference ,
        CL.sClaimDescription ,
        CL.dtLossTo ,
        CL.dtLossFrom ,
        cl.dtClaimMadeFrom ,
        cl.dtClaim1stReported ,
        cb.dtBureauClosed ,
        CL.dtReviewed ,
        CL.lBrokerKey ,
        CL.lCatCodeKey ,
        CL.lEventKey ,
        CL.sLocationDescription ,
        CL.lTypeOfServerityCodeKey ,
        CL.lTypeOfNAICCodeKey ,
        s.source_key ,
        rc.lOrigTypeOfRiskCodeKey,
		CB.sBureauStatus,
		CL.sUMR
 FROM   AW_SRC.openbox_insight.Claim CL
        LEFT JOIN ( SELECT DISTINCT
                            lclaimkey ,
                            lOrigTypeOfRiskCodeKey
                    FROM    AW_SRC.openbox_insight.ClaimMovementRCCSplit
                  ) AS rc ON cl.lClaimKey = rc.lClaimKey
		LEFT JOIN aw_src.openbox_insight.ClaimBureauLloyds cb ON cb.lClaimKey = CL.lClaimKey
        CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'OPENBOX') AS s
                


