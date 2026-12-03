-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_Binder_Policies


CREATE Procedure [Procede].usp_Process_Binder_Policies
	(
		@strBridgeName Varchar(25)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Process_Binder_Policies
* Description: For Binder Policies  - Binder Policy Effective Date needs to be replaced with Master Policy Effective Date
* Input Parameters:	@strBridgeName
* Output Parameters: None. Runs Update Statements on appropriate bridge STG Tables

Execution:
	Exec Procede.usp_Process_Binder_Policies @strBridgeName = 'InwardClaim'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/16/19	MAS					1.00			Initial Script.  
* 07/19/24	MAS									C2CY added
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

        BEGIN TRANSACTION 

												
        
			If @strBridgeName = 'InwardRisk'
				Begin
							
					 ;With CTE as
						(
						Select distinct PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Master_Policy, policynumber
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Master_Effective_Date
						,Case When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
															Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
									End	Master_Expiration_Date
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
						JOIN 
							( select BIND.* from EDW_PREPROD.dbo.VW_D_BINDER BIND 
							JOIN ETL.Procede.[STG_InwardRiskData] STG
							ON [Inward_Risk_ID] collate Latin1_General_CI_AI = BIND.policynumber
							where MasterPolicy <>'' and MasterPolicy <>'N/A'
							) SQ 
						ON MPD.PLCY_NBR = SQ.masterpolicy
						where Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) > 20181030
						and MPD.PLCY_PROD_DEPT_CD in ('C1', 'C3','C2CY')
						)
						-- Update the Staging Table					
						Update STG
							Set [Inward_Risk_Effective_Date] =  CTE.Master_Effective_Date
							,Inward_Risk_Expiration_Date = CTE.Master_Expiration_Date
							,[Former_InwardRisk_ID]= Master_Policy
							, Inward_Risk_Type='BDEC'
						FROM ETL.Procede.[STG_InwardRiskData] STG
						INNER JOIN CTE ON STG.Inward_Risk_ID collate Latin1_General_CI_AI = CTE.policynumber
						WHERE 	CTE.Master_Effective_Date is NOT NULL
																																		
				End	
					
			ELSE If @strBridgeName = 'InwardPremium'
				Begin

				 ;With CTE as
						(
						Select distinct PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Master_Policy, policynumber
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Master_Effective_Date
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
						JOIN 
							( select BIND.* from EDW_PREPROD.dbo.VW_D_BINDER BIND 
							JOIN ETL.[Procede].STG_InwardPremiumData STG
							ON [Inward_Risk_ID] collate Latin1_General_CI_AI = BIND.policynumber
							where MasterPolicy <>'' and MasterPolicy <>'N/A'
							) SQ 
						ON MPD.PLCY_NBR = SQ.masterpolicy
						where Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) > 20181030
						and MPD.PLCY_PROD_DEPT_CD in ('C1', 'C3', 'C2CY')
						)				
					
						-- Update the Staging Table					
						Update STG
							Set [Inward_Risk_Effective_Date] =  CTE.Master_Effective_Date
						FROM ETL.Procede.STG_InwardPremiumData STG
						INNER JOIN CTE  ON STG.Inward_Risk_ID collate Latin1_General_CI_AI = CTE.policynumber
						WHERE 	CTE.Master_Effective_Date is NOT NULL

											
				End		

			ELSE If @strBridgeName = 'InwardLoss'
				Begin

					;With CTE as
						(
						Select distinct PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Master_Policy, policynumber
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_Effective_Date
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
						JOIN 
							( select BIND.* from EDW_PREPROD.dbo.VW_D_BINDER BIND 
							JOIN [ETL].[Procede].STG3_InwardLossData STG
							ON [Inward_Risk_ID] collate Latin1_General_CI_AI = BIND.policynumber
							where MasterPolicy <>'' and MasterPolicy <>'N/A'
							) SQ 
						ON MPD.PLCY_NBR = SQ.masterpolicy
						)
						-- Update the Staging Table					
						Update STG
							Set [Inward_Risk_Effective_Date] =  CTE.Inward_Risk_Effective_Date
						FROM Procede.STG3_InwardLossData STG
						INNER JOIN CTE ON STG.Inward_Risk_ID collate Latin1_General_CI_AI = CTE.policynumber
						WHERE 	CTE.Inward_Risk_Effective_Date is NOT NULL

				End	
					
				ELSE If @strBridgeName = 'InwardClaim'
				Begin

					;With CTE as
						(
						Select distinct PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Master_Policy, policynumber
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_Effective_Date
						From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
						JOIN 
							( select BIND.* from EDW_PREPROD.dbo.VW_D_BINDER BIND 
							JOIN [ETL].[Procede].STG_InwardClaimData STG
							ON [Inward_Risk_ID] collate Latin1_General_CI_AI = BIND.policynumber
							where MasterPolicy <>'' and MasterPolicy <>'N/A'
							) SQ 
						ON MPD.PLCY_NBR = SQ.masterpolicy
						)
						-- Update the Staging Table					
						Update STG
							Set [Inward_Risk_Effective_Date] =  CTE.Inward_Risk_Effective_Date
						FROM Procede.STG_InwardClaimData STG
						INNER JOIN CTE ON STG.Inward_Risk_ID collate Latin1_General_CI_AI = CTE.policynumber
						WHERE 	CTE.Inward_Risk_Effective_Date is NOT NULL

									
				End
								
					  
           
	COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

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

