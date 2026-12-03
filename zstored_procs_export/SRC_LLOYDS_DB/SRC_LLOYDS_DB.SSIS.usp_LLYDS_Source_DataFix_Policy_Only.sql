-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Source_DataFix_Policy_Only


CREATE PROCEDURE [SSIS].[usp_LLYDS_Source_DataFix_Policy_Only]					
  					
AS 					
    BEGIN					
					
/**********************************************************************************************************					
* SP Name:usp_LLYDS_Source_DataFix					
* Parameters: None					
*  					
* Purpose: Purpose to fix data at the source tables before it flows into EDW					
*					
* Created By: rmotiani					
* Created On: 07/24/2009					
* Modified by:					
* Paul Creedon		21-Mar-13	Changed the logic for date of loss		
**      03/03/2015  Robert Mc Gonigle  Added code that was in its own SQL task in package					
**                                       PKG_ETL_Lloyds_Source_Extract.					
**                                       Moved the execution of this proc from PKG_ETL_Lloyds_Source_Extract					
**                                       to LG_Lloyds_Source_Extract_ATT_Mapping.					
**                                       Openbox data in SRC_LLOYDS_DB is now loaded as part of the insight job.					
**                                       AccuRev 1309, INC0192800, CCB #4878.					
**      03/27/2015 Robert Mc Gonigle  Made claim recovery sign correction code idempotent.					
**                                      AccuRev 1352, INC0197260, CCB #4961.					
**		31Oct2018	Paul Cusack		Adjusted for Policy table only -- Nov 6 2018 - DEV refreshed without notification
**		15Nov2018	Paul Cusack		Adjusted so that the SSIS package does not conflict with the Audit process - EDW-2246
*********************************************************************************************************/					
					
					
/*****************************************					
Update Parent and Child keys on Policy					
******************************************/					
					
--pc fix for multiple policies in a policy folder (marine cargo and aviation) - will need additional review if we start writing business renewing in the same yoa					
UPDATE  SRC_LLOYDS_DB.rt.RPT_LS_Policy set 					
child_policy_key = x.lpolicykey					
            FROM    SRC_LLOYDS_DB.rt.RPT_LS_Policy p					
                    INNER JOIN ( SELECT sPolicyNo ,					
                                        lpolicykey,					
                                        sPolicyReference ,					
                                        nYearOfAccount					
                                 FROM   SRC_LLOYDS_DB.rt.RPT_LS_Policy					
                               ) x ON p.sPolicyNo + right(p.sPolicyReference,1) = x.sPolicyNo + right(x.sPolicyReference,1)					
                                      AND p.nYearOfAccount + 1 = x.nYearOfAccount 					
                                      					
UPDATE  SRC_LLOYDS_DB.rt.RPT_LS_Policy set 					
parent_policy_key = x.lpolicykey					
            FROM    SRC_LLOYDS_DB.rt.RPT_LS_Policy p					
                    INNER JOIN ( SELECT sPolicyNo ,					
                                        lpolicykey,					
                                        sPolicyReference ,					
                                        nYearOfAccount					
                                 FROM   SRC_LLOYDS_DB.rt.RPT_LS_Policy					
                               ) x ON p.sPolicyNo + right(p.sPolicyReference,1) = x.sPolicyNo + right(x.sPolicyReference,1)					
                                      AND p.nYearOfAccount - 1 = x.nYearOfAccount   					
					
END					
