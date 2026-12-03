-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_claim


CREATE PROCEDURE SSIS.usp_llyds_lookup_lloyds_claim
AS 

/**********************************************************************************
**     Name:    SSIS.usp_llyds_lookup_lloyds_claim.sql
**     Desc:    Build Lookup tables for LOOKUP_LLOYDS_CLAIM
**     Tables:  
**	 	   
**		   EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/04/2011	Rohit Motiani   Initial Version
**		2025-01-15	Maxwell Hill	SF-328 Add Actuarial LOB and Lloyd's LOB

**********************************************************************************/




    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = 'SSIS.usp_llyds_lookup_lloyds_claim'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

			DECLARE @vs_print_message NVARCHAR(2000)= ''

			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM

			INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM
					( LClaimSummaryKey ,
					  ClaimMovementDate ,
					  acc_period,
					  scm_msg_no,
                      lpsono,
                      lpsodate,
					  SectionReference ,
					  SCMReference ,
					  STATUS ,
					  Broker ,
					  YearOfAccount ,
					  TrustFund ,
					  RCC ,
					  FIL2 ,
					  FIL4 ,
					  [2ndFIL4] ,
					  CountryOfRegulation ,
					  ClaimAssured ,
					  DateofLossFrom ,
					  DateofLossTo ,
					  ClaimMadeFrom ,
					  ClaimMadeTo ,
					  CatCode ,
					  EventDescription ,
					  SeverityCode ,
					  SeverityDescription ,
					  TransactionTypeCode ,
					  TransactionType ,
					  ReserveQualifierCode ,
					  ReserveQualifier ,
					  ReserveType ,
					  DateAdvised ,
					  BureauLastSeen ,
					  LatestMovementReference ,
					  SignedLinePC ,
					  OriginalCCY ,
					  SettlementCCY ,
					  OriginalCCYROE ,
					  SettlementCCYROE ,
					  OCBureauPaidtoDate ,
					  OCBureauOutstanding ,
					  OCSyndicateOutstanding ,
					  SettlementCCYBureauPaidtoDate ,
					  SettlementCCYBureauOutstanding ,
					  SettlementCCYSyndicateOutstanding ,
					  OCSyndicatePaidtoDate ,
					  SettlementCCYSyndicatePaidtoDate ,
					  LOB ,
					  PolicyNumber ,
					  BrokerCompany ,
					  LOBName ,
					  Department ,
					  BusinessType ,
					  CatName ,
					  lClaimMovementKey,
					  UMR,
					  UCR,
					claim_movement_desc,
					claim_desc,
          assured
					)
					SELECT  LClaimSummaryKey ,
							ClaimMovementDate ,
							acc_period,
					        scm_msg_no,
                            lpsono,
                            lpsodate,
							SectionReference ,
							SCMReference ,
							STATUS ,
							Broker ,
							YearOfAccount ,
							TrustFund ,
							RCC ,
							FIL2 ,
							FIL4 ,
							2 ndFIL4 ,
							CountryOfRegulation ,
							ClaimAssured ,
							DateofLossFrom ,
							DateofLossTo ,
							ClaimMadeFrom ,
							ClaimMadeTo ,
							CatCode ,
							EventDescription ,
							SeverityCode ,
							SeverityDescription ,
							TransactionTypeCode ,
							TransactionType ,
							ReserveQualifierCode ,
							ReserveQualifier ,
							ReserveType ,
							DateAdvised ,
							BureauLastSeen ,
							LatestMovementReference ,
							SignedLinePC ,
							OriginalCCY ,
							SettlementCCY ,
							OriginalCCYROE ,
							SettlementCCYROE ,
							OCBureauPaidtoDate ,
							OCBureauOutstanding ,
							OCSyndicateOutstanding ,
							SettlementCCYBureauPaidtoDate ,
							SettlementCCYBureauOutstanding ,
							SettlementCCYSyndicateOutstanding ,
							OCSyndicatePaidtoDate ,
							SettlementCCYSyndicatePaidtoDate ,
							LOB ,
							PolicyNumber ,
							BrokerCompany ,
							LOBName ,
							Department ,
							BusinessType ,
							CatName ,
							lClaimMovementKey,
					  UMR,
					  UCR,
					claim_movement_desc,
					claim_desc,
          assured
					FROM    SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_Claim 

					
		/*Avoid risk of duplication (looking at you [MAP_CONTRACT_EDW]) by applying as update*/
		UPDATE	llc
		SET		[Actuarial_LOB] = COALESCE(ape.Actuarial_LOB, mce.ActuarialLOB, lds.[Actuarial LOB_Code] COLLATE DATABASE_DEFAULT),
				[Lloyds_LOB_Name] = alob.[Lloyds Line Of Business_Name] COLLATE DATABASE_DEFAULT,
				[Lloyds_LOB_Code] = alob.[Lloyds Line Of Business_Code] COLLATE DATABASE_DEFAULT
		FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM llc
		LEFT JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ape ON ape.PLCY_NBR COLLATE DATABASE_DEFAULT = llc.policynumber
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mce ON mce.SECTION_REFERENCE COLLATE DATABASE_DEFAULT = llc.SectionReference
		LEFT JOIN [MDS].[mdm].[Lloyds_Dummy_Signings] lds ON lds.[name] COLLATE DATABASE_DEFAULT = SUBSTRING(llc.SectionReference, 1, LEN(lds.[name])) AND lds.[lloyds risk code_Code] COLLATE DATABASE_DEFAULT = RTRIM(llc.[RCC])
		LEFT JOIN [MDS].[mdm].[Actuarial_LOB] alob ON alob.[code] COLLATE DATABASE_DEFAULT = COALESCE(ape.[Actuarial_LOB], mce.[ActuarialLOB], lds.[Actuarial LOB_Code] COLLATE DATABASE_DEFAULT)

			
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        /*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
		
    END CATCH	


