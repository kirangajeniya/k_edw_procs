-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_Genius_ReInsuranceDesig


CREATE Procedure Procede.usp_Process_Genius_ReInsuranceDesig

	(
		@strBridgeName Varchar(25)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Process_Genius_ReInsuranceDesig
* Description: Processes the Genius Bridge Data to pick the correct ReInsurance Designation Code 2
* Input Parameters:	@strBridgeName
* Output Parameters: None. Runs Update Statements on appropriate bridge STG Tables

Execution:
	Exec Procede.usp_Process_Genius_ReInsuranceDesig @strBridgeName = 'InwardClaim'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 07/12/11	Vikram Bade			1.00			Initial Script. The Table [Procede].[InwardRisk_CededPolicyMap] is pre-loaded in the LG Package. 
*												This table has the Mapping between Inward Risk and Ceded Policy for all combinations.
* 08/11/11	Vikram Bade			1.01			The Case Statement was wrong for PLA_NUIC_A/B_08. It was mapped to 08GCB instead of 08ACC
* 08/29/12	Vikram Bade			1.02			We received new ReInsurance Desginations from Aimee. Updated the HYBRID Logic to include new inward risks mapping to multiple Contract Layers.
* 09/27/12	Vikram Bade			2.00			Removed the Claim Block as we no longer need RD2 at Claim level as we are sending at Loss Level
												Completely changed the logic and we will now use the Mapping table which has the combinations taken care.
* 03/18/14  MAS					3.00			Removed etl_controller update
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
    BEGIN TRY 

        --BEGIN TRANSACTION 
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DistRisks') AND Type = 'U') 
						BEGIN
							DROP TABLE #DistRisks
						END	
						
						--Distinct Risks from the Ceded Policy Map Table.
						Select Inward_Risk_ID,COUNT(*) CNT into #DistRisks From [Procede].[InwardRisk_CededPolicyMap] CPD Group by Inward_Risk_ID
												
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#useTable') AND Type = 'U') 
						BEGIN
							DROP TABLE #useTable
						END
									
						--Pick all Inward Risks where the Count is More than 1, meaning multiple
						Select * into #useTable from [Procede].[InwardRisk_CededPolicyMap] Where Inward_Risk_ID IN
							(Select Inward_Risk_ID from #DistRisks Where CNT > 1)
							
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FinalCombinations') AND Type = 'U') 
						BEGIN
							DROP TABLE #FinalCombinations
						END							
												
						--Get the Final Combinations for each Inward Risk.
						SELECT o.Inward_Risk_ID
								,substring(D.alist,2,8000) As Combinations
								Into #FinalCombinations
								From
								(SELECT Inward_Risk_ID FROM #useTable GROUP BY Inward_Risk_ID
								 ) O
								 CROSS APPLY
								(Select
									',' + Contract_Layer_Code as [text()] 
									From #useTable PBM
									Where O.Inward_Risk_ID = PBM.Inward_RIsk_ID
									Order by Contract_Layer_Code
									for xml path('')
								) D(alist)
								
								
			If @strBridgeName = 'InwardPremium'
				Begin
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#PremiumRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #PremiumRiskData
						END	
						
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#PremiumReInsuranceDesigPick') AND Type = 'U') 
						BEGIN
							DROP TABLE #PremiumReInsuranceDesigPick
						END
							
						--First, get Distinct Inward Risk ID's we have in Inward Premium Data for Genius which needs to map to ReInsurance Designation 2
						Select Distinct Inward_Risk_ID,Convert(Varchar(5),NULL) UDF_9_ReInsuranceDesig2 Into #PremiumRiskData From ETL.Procede.STG_InwardPremiumData Where Transaction_Source ='GENIUS'
					
					
						--Update the ReInsurance Designation in the above TEMP table where there is One-To-One mapping between Inward Risk and Contract Layer
						Update #PremiumRiskData
								Set UDF_9_ReInsuranceDesig2 = Procede_ReInsurance_DesigCode
							From [Procede].[InwardRisk_CededPolicyMap] CPD
								Inner Join #PremiumRiskData RD
									on RD.Inward_Risk_ID = CPD.Inward_Risk_ID
								Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
									on RDM.ReInsurance_Desig = CPD.Contract_Layer_Code
							Where CPD.Inward_Risk_ID IN
								(Select Inward_Risk_ID from #DistRisks Where CNT = 1)
								/*(
									Select 
										Inward_Risk_ID 
									From [Procede].[InwardRisk_CededPolicyMap] CPD
									Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
											on RDM.ReInsurance_Desig = CPD.Contract_Layer_Code
									Group by Inward_Risk_ID
									Having COUNT(*) = 1
								)*/
								
						--Update the ReInsurance Designation in the above TEMP table where there is One to MANY mapping between Inward Risk and Contract Layer
						Update #PremiumRiskData
								Set UDF_9_ReInsuranceDesig2 = Procede_ReInsurance_DesigCode
							From #PremiumRiskData RD
								Inner Join #FinalCombinations FC 
									on RD.Inward_Risk_ID = FC.Inward_Risk_ID
								Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
									on RDM.ReInsurance_Desig = FC.Combinations
							Where RD.Inward_Risk_ID IN
								(Select Inward_Risk_ID from #DistRisks Where CNT > 1)								
								
					--Finally, Update the STG Table with the ReInsurance Designation to be passed for those which is applicable
					Update 
							ETL.Procede.STG_InwardPremiumData
							Set UDF_9_ReInsuranceDesig2 = RD.UDF_9_ReInsuranceDesig2
							From ETL.Procede.STG_InwardPremiumData STG_CLM_DATA
								Inner Join #PremiumRiskData RD
									on RD.Inward_Risk_ID = STG_CLM_DATA.Inward_Risk_ID
							Where RD.UDF_9_ReInsuranceDesig2 is Not Null
							And 	STG_CLM_DATA.Transaction_Source = 'GENIUS'
					
				End		
			ELSE If @strBridgeName = 'InwardLoss'
				Begin
				
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#LossRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #LossRiskData
						END	
						
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#LossReInsuranceDesigPick') AND Type = 'U') 
						BEGIN
							DROP TABLE #LossReInsuranceDesigPick
						END
							
						--First, get Distinct Inward Risk ID's we have in Inward Loss Data for Genius which needs to map to ReInsurance Designation 2
						Select Distinct Inward_Risk_ID,Convert(Varchar(5),NULL) UDF_9_ReInsuranceDesig2 Into #LossRiskData From ETL.Procede.STG_InwardLossData Where Transaction_Source ='GENIUS'
					
					
						--Update the ReInsurance Designation in the above TEMP table where there is One-To-One mapping between Inward Risk and Contract Layer
						Update #LossRiskData
								Set UDF_9_ReInsuranceDesig2 = Procede_ReInsurance_DesigCode
							From [Procede].[InwardRisk_CededPolicyMap] CPD
								Inner Join #LossRiskData RD
									on RD.Inward_Risk_ID = CPD.Inward_Risk_ID
								Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
									on RDM.ReInsurance_Desig = CPD.Contract_Layer_Code
							Where CPD.Inward_Risk_ID IN
								(Select Inward_Risk_ID from #DistRisks Where CNT = 1)
								/*(
									Select 
										Inward_Risk_ID 
									From [Procede].[InwardRisk_CededPolicyMap] CPD
									Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
											on RDM.ReInsurance_Desig = CPD.Contract_Layer_Code
									Group by Inward_Risk_ID
									Having COUNT(*) = 1
								)*/
								
						--Update the ReInsurance Designation in the above TEMP table where there is One to MANY mapping between Inward Risk and Contract Layer
						Update #LossRiskData
								Set UDF_9_ReInsuranceDesig2 = Procede_ReInsurance_DesigCode
							From #LossRiskData RD
								Inner Join #FinalCombinations FC 
									on RD.Inward_Risk_ID = FC.Inward_Risk_ID
								Inner Join DM_DataStandard.Procede.ReInsurance_Desig_Map RDM
									on RDM.ReInsurance_Desig = FC.Combinations
							Where RD.Inward_Risk_ID IN
								(Select Inward_Risk_ID from #DistRisks Where CNT > 1)								
								
					--Finally, Update the STG Table with the ReInsurance Designation to be passed for those which is applicable
					Update 
							ETL.Procede.STG_InwardLossData
							Set UDF_9_ReInsuranceDesig2 = RD.UDF_9_ReInsuranceDesig2
							From ETL.Procede.STG_InwardLossData STG_CLM_DATA
								Inner Join #LossRiskData RD
									on RD.Inward_Risk_ID = STG_CLM_DATA.Inward_Risk_ID
							Where RD.UDF_9_ReInsuranceDesig2 is Not Null
							And 	STG_CLM_DATA.Transaction_Source = 'GENIUS'
					
				End		
				
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id					  
           
	--COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            --BEGIN
            --    ROLLBACK TRANSACTION ;
            --END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Mapping Reinsurance Designation '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH
