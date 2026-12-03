
CREATE  VIEW openbox_insight.[raw_policy_section]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_policy_section
	**		Desc:	Used as the source for the lloyds section etl.
	**
	**		Date:			Author:			Description:a
	**		----------		-----------		--------------------------------------
	**		18/08/2011		Neil Reilly		A view to present the lloyds policy section 
	**										data as it appears in the source tables.
	**		
	**********************************************************************************/

--this needs cleaning up

        SELECT  p.lPolicyKey , -- as external_policy_key
            PS.lPolicySectionKey , -- AS external_section_key ,
            PS.lPolicySectionKey AS external_section_key ,
            ps.lOriginalPolicySectionKey ,
            ps.lOriginalPolicySectionKey AS external_original_section_key,
            sSectionDescription , -- AS section_name ,
            EIS.lEntitystatememberKey, -- AS external_status_key ,
            EIS.lEntitystatememberKey AS external_status_key ,
            sSectionReference, -- AS section_reference ,
            PS.dtPeriodFrom , --CAST (PS.dtPeriodFrom AS DATE) AS section_start_date ,
            ps.lTypeOfSectionKey, --AS external_section_type_key
			ps.lApplicableTreatyKey,
            p.source_key
    FROM    AW_SRC.openbox_insight.PolicySection PS
            JOIN AW_STG.openbox_insight.raw_policy P ON PS.lPolicyActivityKey = P.lPolicyActivityKey
            --JOIN AW_STG.openbox_insight.raw_policy P ON PS.lPolicyKey = P.lPolicyKey
            
            --JOIN src_lloyds_db..policy P ON PS.lPolicyActivityKey = P.lActivePolicyActivityKey
            JOIN AW_SRC.openbox_insight.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
    WHERE   EIS.lEntitykey = 614               
                                        


