-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_Genius_TradeCredit


CREATE Procedure Procede.usp_Process_Genius_TradeCredit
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
* 09/26/12	Vikram Bade			1.00			Initial Script. 
* 03/18/14  MAS									Removed etl_controller update
* 06/11/14  VB									Updated the logic for TC to use the Policy Number and Renewal Number. Also update to use Claims Made date for TC without TM too.
* 09/10/15	MAS									Include TM policies in the update
* 11/01/24 MAS				use the Policy Effective date to update the Accounting Start date when there is no master.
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
        
			If @strBridgeName = 'InwardPremium'
				Begin
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#IPRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #IPRiskData
						END	
												
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#PremiumTransRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #PremiumTransRiskData
						END
													
						;With CTE as
						(
						select 
						ROW_NUMBER() OVER (PARTITION BY SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1))  ORDER BY BE_ID Desc) as RowNumb
						,Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date
							From 
							(
								Select 
								BE_ID
								,PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID
								,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_Effective_Date
								,Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End	Inward_Risk_Expiration_Date
								From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD Where PLCY_NBR like 'TM%'
							) SQ
						)

						--Pick the Dates to use for Child Policies.
						Select Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date,SUBSTRING(Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS,1,2)  FileSuffix
							,SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3) RiskNumber
							,SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode
						INTO #IPRiskData
						From CTE Where RowNumb = 1
						
						--Get the Distinct Data from the STG Transactional Table.
						Select Distinct Inward_Risk_ID,Inward_Risk_Effective_Date,Accounting_Period_StartDate,Accounting_Period_EndDate,SUBSTRING(Inward_Risk_ID,1,2) FileSuffix,
							CASE
								When CharIndex('-',SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1) > 0 THEN 
										SUBSTRING(SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1,CharIndex('-',Inward_Risk_ID,1)-3)
								Else SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3)
							END RiskNumber,
							SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode,
							Null as UseAccountingStartDate,Null as UseAccountingEndDate
						INTO #PremiumTransRiskData
						From Procede.STG_InwardPremiumData Where (Inward_Risk_ID like 'TC%' OR Inward_Risk_ID like 'TM%')
						And Transaction_Source = 'GENIUS'		
										
													
						--Delete the Transactions which DO NOT HAVE A MASTER RECORD
						--SD-310614 -DO NOT DELETE- use the Policy Effective date to update the Accounting Start Date
						--DELETE PTRD
						--From #PremiumTransRiskData PTRD
						--	Left Outer Join #IPRiskData PRD
						--		on PRD.RiskNumber = PTRD.RiskNumber And PTRD.RenCode = PRD.RenCode
						--Where PRD.RiskNumber is NULL
						
						Update #PremiumTransRiskData
						Set UseAccountingStartDate = PTRD.Inward_Risk_Effective_Date
						, UseAccountingEndDate = Accounting_Period_EndDate
						From #PremiumTransRiskData PTRD
							Left Outer Join #IPRiskData PRD
								on PRD.RiskNumber = PTRD.RiskNumber And PTRD.RenCode = PRD.RenCode
						Where PRD.RiskNumber is NULL

															
						--Update the Accounting Periods to use in the Staging table before Final Update
						Update #PremiumTransRiskData
						Set UseAccountingStartDate = PRD.Inward_Risk_Effective_Date,UseAccountingEndDate = PRD.Inward_Risk_Expiration_Date
							FROM #PremiumTransRiskData	PTRD
								Left Outer Join #IPRiskData PRD
									on PRD.RiskNumber = PTRD.RiskNumber And PTRD.RenCode = PRD.RenCode
							Where PRD.RiskNumber is NOT NULL
																
						--Finally, Update the Staging Table for Final Processing						
						Update Procede.STG_InwardPremiumData
							Set Accounting_Period_StartDate = UseAccountingStartDate
							,Accounting_Period_EndDate = UseAccountingEndDate
						From Procede.STG_InwardPremiumData STGPREM
							INNER JOIN #PremiumTransRiskData PTRD
								on STGPREM.Inward_Risk_ID = PTRD.Inward_Risk_ID
								And PTRD.RiskNumber = CASE
										When CharIndex('-',SUBSTRING(STGPREM.Inward_Risk_ID,3,CharIndex('/',STGPREM.Inward_Risk_ID,1)-3),1) > 0 THEN 
												SUBSTRING(SUBSTRING(STGPREM.Inward_Risk_ID,3,CharIndex('/',STGPREM.Inward_Risk_ID,1)-3),1,CharIndex('-',STGPREM.Inward_Risk_ID,1)-3)
										Else SUBSTRING(STGPREM.Inward_Risk_ID,3,CharIndex('/',STGPREM.Inward_Risk_ID,1)-3)
									END
								And PTRD.RenCode= SUBSTRING(STGPREM.Inward_Risk_ID,CharIndex('/',STGPREM.Inward_Risk_ID,1)+1,LEN(STGPREM.Inward_Risk_ID) - CharIndex('/',STGPREM.Inward_Risk_ID,1)) 
						WHERE 	STGPREM.Inward_Risk_ID like 'TC%' OR STGPREM.Inward_Risk_ID like 'TM%'
																																		
				End		
			/*ELSE If @strBridgeName = 'InwardLoss'
				Begin
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#ILRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #ILRiskData
						END	
												
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#LossTransRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #LossTransRiskData
						END
													
						;With CTE as
						(
						select 
						ROW_NUMBER() OVER (PARTITION BY SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1))  ORDER BY BE_ID Desc) as RowNumb
						,Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date
							From 
							(
								Select 
								BE_ID
								,PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID
								,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_Effective_Date
								,Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End	Inward_Risk_Expiration_Date
								From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD Where PLCY_NBR like 'TM%'
							) SQ
						)

						--Pick the Dates to use for Child Policies.
						Select Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date,SUBSTRING(Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS,1,2)  FileSuffix
							,SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3) RiskNumber 
							,SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode
						INTO #ILRiskData
						From CTE Where RowNumb = 1
						
						--Get the Distinct Data from the STG Transactional Table.
						Select Distinct Inward_Risk_ID,Inward_Risk_Effective_Date,Accounting_Period_Start_Date,Accounting_Period_End_Date,SUBSTRING(Inward_Risk_ID,1,2) FileSuffix,
							CASE
								When CharIndex('-',SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1) > 0 THEN 
										SUBSTRING(SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1,CharIndex('-',Inward_Risk_ID,1)-3)
								Else SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3)
							END RiskNumber,
							SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode,
							Null as UseAccountingStartDate,Null as UseAccountingEndDate
						INTO #LossTransRiskData
						From Procede.STG_InwardLossData Where Inward_Risk_ID like 'TC%' And Transaction_Source = 'GENIUS'		
										
													
						--Delete the Transactions which DO NOT HAVE A MASTER RECORD
						DELETE PTRD
						From #LossTransRiskData PTRD
							Left Outer Join #ILRiskData PRD
								on PRD.RiskNumber = PTRD.RiskNumber And PTRD.RenCode = PRD.RenCode
						Where PRD.RiskNumber is NULL
															
						--Update the Accounting Periods to use in the Staging table before Final Update
						Update #LossTransRiskData
						Set UseAccountingStartDate = PRD.Inward_Risk_Effective_Date,UseAccountingEndDate = PRD.Inward_Risk_Expiration_Date
							FROM #LossTransRiskData	PTRD
								Left Outer Join #ILRiskData PRD
									on PRD.RiskNumber = PTRD.RiskNumber And PTRD.RenCode = PRD.RenCode
							Where PRD.RiskNumber is NOT NULL
																
						--Finally, Update the Staging Table for Final Processing						
						Update Procede.STG_InwardLossData
							Set Accounting_Period_Start_Date = UseAccountingStartDate
							,Accounting_Period_End_Date = UseAccountingEndDate
						From Procede.STG_InwardLossData STGLOSS
							INNER JOIN #LossTransRiskData PTRD
								on STGLOSS.Inward_Risk_ID = PTRD.Inward_Risk_ID
								And PTRD.RiskNumber = CASE
										When CharIndex('-',SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3),1) > 0 THEN 
												SUBSTRING(SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3),1,CharIndex('-',STGLOSS.Inward_Risk_ID,1)-3)
										Else SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3)
									END
								And PTRD.RenCode= SUBSTRING(STGLOSS.Inward_Risk_ID,CharIndex('/',STGLOSS.Inward_Risk_ID,1)+1,LEN(STGLOSS.Inward_Risk_ID) - CharIndex('/',STGLOSS.Inward_Risk_ID,1)) 
						WHERE 	STGLOSS.Inward_Risk_ID like 'TC%' 
					
				End	*/	
				ELSE If @strBridgeName = 'InwardClaim'
				Begin
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#ICRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #ICRiskData
						END	
												
						--Drop the Temporary Table if it already exists.
						IF  EXISTS 
							(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#ClaimTransRiskData') AND Type = 'U') 
						BEGIN
							DROP TABLE #ClaimTransRiskData
						END
													
						;With CTE as
						(
						select 
						ROW_NUMBER() OVER (PARTITION BY SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1))  ORDER BY BE_ID Desc) as RowNumb
						,Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date
							From 
							(
								Select 
								BE_ID
								,PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID
								,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_Effective_Date
								,Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End	Inward_Risk_Expiration_Date
								From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD Where PLCY_NBR like 'TM%'
							) SQ
						)

						--Pick the Dates to use for Child Policies.
						Select Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS Inward_Risk_ID,Inward_Risk_Effective_Date,Inward_Risk_Expiration_Date,SUBSTRING(Inward_Risk_ID COLLATE SQL_Latin1_General_CP1_CI_AS,1,2)  FileSuffix
							,SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3) RiskNumber
							,SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode
						INTO #ICRiskData
						From CTE Where RowNumb = 1
						
						--Get the Distinct Data from the STG Transactional Table.
						Select Distinct Inward_Risk_ID,Inward_Risk_Effective_Date,Claims_Made_Date,SUBSTRING(Inward_Risk_ID,1,2) FileSuffix,
							CASE
								When CharIndex('-',SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1) > 0 THEN 
										SUBSTRING(SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3),1,CharIndex('-',Inward_Risk_ID,1)-3)
								Else SUBSTRING(Inward_Risk_ID,3,CharIndex('/',Inward_Risk_ID,1)-3)
							END RiskNumber,
							SUBSTRING(Inward_Risk_ID,CharIndex('/',Inward_Risk_ID,1)+1,LEN(Inward_Risk_ID) - CharIndex('/',Inward_Risk_ID,1)) RenCode,
							Null as UseClaims_Made_Date
						INTO #ClaimTransRiskData
						From Procede.STG_InwardClaimData Where (Inward_Risk_ID like 'TC%' OR Inward_Risk_ID like 'TM%')
						And Claim_Source = 'GENIUS'		
										
													
						--Delete the Transactions which DO NOT HAVE A MASTER RECORD
						--As per the New Plan, do not delete which do not have master
						/*DELETE PTRD
						From #ClaimTransRiskData PTRD
							Left Outer Join #ICRiskData PRD
								on PRD.RiskNumber = PTRD.RiskNumber
						Where PRD.RiskNumber is NULL*/
															
						--Update the Accounting Periods to use in the Staging table before Final Update
						Update #ClaimTransRiskData
						Set UseClaims_Made_Date = PRD.Inward_Risk_Effective_Date
							FROM #ClaimTransRiskData	PTRD
								Left Outer Join #ICRiskData PRD
									on PRD.RiskNumber = PTRD.RiskNumber  And PTRD.RenCode = PRD.RenCode
							Where PRD.RiskNumber is NOT NULL
							
						Update #ClaimTransRiskData
						Set UseClaims_Made_Date = PTRD.Inward_Risk_Effective_Date
							FROM #ClaimTransRiskData	PTRD
								Left Outer Join #ICRiskData PRD
									on PRD.RiskNumber = PTRD.RiskNumber  And PTRD.RenCode = PRD.RenCode
							Where PRD.RiskNumber is NULL
																
						--Finally, Update the Staging Table for Final Processing						
						Update Procede.STG_InwardClaimData
							Set Claims_Made_Date = UseClaims_Made_Date
						From Procede.STG_InwardClaimData STGLOSS
							INNER JOIN #ClaimTransRiskData PTRD
								on STGLOSS.Inward_Risk_ID = PTRD.Inward_Risk_ID
								And PTRD.RiskNumber = CASE
											When CharIndex('-',SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3),1) > 0 THEN 
													SUBSTRING(SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3),1,CharIndex('-',STGLOSS.Inward_Risk_ID,1)-3)
											Else SUBSTRING(STGLOSS.Inward_Risk_ID,3,CharIndex('/',STGLOSS.Inward_Risk_ID,1)-3)
										END
								And PTRD.RenCode= SUBSTRING(STGLOSS.Inward_Risk_ID,CharIndex('/',STGLOSS.Inward_Risk_ID,1)+1,LEN(STGLOSS.Inward_Risk_ID) - CharIndex('/',STGLOSS.Inward_Risk_ID,1)) 
						WHERE 	STGLOSS.Inward_Risk_ID like 'TC%' OR STGLOSS.Inward_Risk_ID like 'TM%'
					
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
