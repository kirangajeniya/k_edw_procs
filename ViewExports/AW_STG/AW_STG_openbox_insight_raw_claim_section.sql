
CREATE  VIEW openbox_insight.[raw_claim_section]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_claim_section
	**		Desc:	Used as the source for the lloyds claim_section etl.
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		18/08/2011		Neil Reilly		A view to present the lloyds claim_section 
	**										data as it appears in the source tables.
	**		
	**********************************************************************************/


SELECT  CS.lClaimSectionKey AS external_claim_section_mapping_key,
        CL.lClaimKey AS external_claim_key,
        CS.lTransactionTypeKey AS external_transaction_type_mapping_key
FROM    AW_SRC.openbox_insight.Claim CL
        INNER JOIN AW_SRC.openbox_insight.ClaimSection CS ON CS.lClaimKey = CL.lClaimKey


                


