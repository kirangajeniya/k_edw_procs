-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Producer_Lookup_Tables


CREATE PROCEDURE SSIS.usp_STG_Producer_Lookup_Tables (@FullBuild INT = 0)
AS 

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_lASt_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        --
        @CurrEarned   VARCHAR(7) , 
        @LatestEarned VARCHAR(7)

    SET @v_error = 0
    SET @v_process_name = 'SSIS.usp_STG_Producer_Lookup_Tables'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
			
			/* Start of logic */

                        -- latest available earned premium
                        SELECT @LatestEarned = [etlData]
                           FROM [EDW_Staging].[dbo].[_ETLControl]
                           WHERE etlKey = 'GrossEarningsBuiltPeriod'

                        -- last earned premium loaded to lookup table
                        SELECT @CurrEarned = LEFT(CONVERT(VARCHAR(10), MAX(AccountingPeriodCutoffLDOM) , 111),7) 
                           FROM EDW_PREPROD.dbo.LOOKUP_PRODUCER_EARNINGS
                           WHERE [Earned Premium (USD)] <> 0

                        -- load earned premium since newer data exists
                        IF @LatestEarned > @CurrEarned
                        BEGIN
                           SELECT @FullBuild = 1
                        END 

                        -- load earned premium if newer data (as above), or if parameter 1 passed on call (manual force rebuild)
                        -- 
                        IF @FullBuild = 1
                        BEGIN

			/* Remove rows from table */
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PRODUCER_EARNINGS

			/* Insert rows into target table */
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_PRODUCER_EARNINGS
			SELECT 
				CASE WHEN LOB_CD IN ('ENER') THEN 'Energy'
				ELSE
					CASE [Product Department Name]
						WHEN 'Fronted Property' THEN 'General Property'
						WHEN 'Property' THEN 'General Property'
						WHEN 'Healthcare PL' THEN 'Healthcare'
						WHEN 'Professional Lines' THEN 'Professional Liability'
						WHEN 'European Errors and Omissions' THEN 'Professional Liability'
						ELSE [Product Department Name]
					END
				END collate databASe_default AS [Revised Product Department Name],
				CASE [Product Department Name]
					WHEN 'Energy' THEN 'PROPERTY'
					WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
					ELSE [Product Group Name] 
				END  AS [Product Group Name],
				[Broker Code]  AS [Broker Code],
				BRKRGRP_CD AS [Broker Group Code],
				BranchGroup AS [Branch Group],
				REPLACE(BranchGroup,'Uncoded','-9999') AS [Branch Group Code],
				TransactionBranchCode  AS TransactionBranchCode,
				CAST(LEFT(AccountingPeriod,4) AS INT) AcctPeriodYear,
				CAST(RIGHT(AccountingPeriod,2) AS INT) AcctPeriodMonth,
				SUM([Earned Premium (USD)]) AS [Earned Premium (USD)],
				DATEADD(dd,-1,DATEADD(m,1,CAST(AccountingPeriod + '/01' AS DATETIME)))  AS AccountingPeriodLDOM,
				CAST(LEFT(AdjAccountPeriod,4) AS INT) AcctPeriodCutOffYear,
				CAST(RIGHT(AdjAccountPeriod,2) AS INT) AcctPeriodCutOffMonth,
				DATEADD(dd,-1,DATEADD(m,1,CAST(AdjAccountPeriod + '/01' AS DATETIME)))  AS AccountingPeriodCutOffLDOM
			FROM 
				EARNINGS.dbo.tbl_ep_gp ep
			WHERE 
				[Product Department Name] not in ('-9999', 'Chubb Business', 'Lexington MGA' , 'Fronted Property')
			GROUP BY
				CASE 
					WHEN LOB_CD IN ('ENER') THEN 'Energy'
				ELSE	
					CASE [Product Department Name]
						WHEN 'Fronted Property' THEN 'General Property'
						WHEN 'Property' THEN 'General Property'
						WHEN 'Healthcare PL' THEN 'Healthcare'
						WHEN 'Professional Lines' THEN 'Professional Liability'
						WHEN 'European Errors and Omissions' THEN 'Professional Liability'
						ELSE [Product Department Name]
					END
				END,
				CASE [Product Department Name]
					WHEN 'Energy' THEN 'PROPERTY'
					WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
					ELSE [Product Group Name]
				END,
				[Broker Code],
				BRKRGRP_CD,
				BranchGroup,
				TransactionBranchCode,
				LEFT(AccountingPeriod,4),
				RIGHT(AccountingPeriod,2),
				DATEADD(dd,-1,DATEADD(m,1,CAST(AccountingPeriod + '/01' AS DATETIME))),
				CAST(LEFT(AdjAccountPeriod,4) AS INT),
				CAST(RIGHT(AdjAccountPeriod,2) AS INT),
				DATEADD(dd,-1,DATEADD(m,1,CAST(AdjAccountPeriod + '/01' AS DATETIME)))
	                END

	
			/* Remove rows from table */
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PRODUCER_CLAIMS

			/* Insert rows into target table */
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_PRODUCER_CLAIMS
			SELECT
				CASE WHEN PLCY_LOB_CD IN ('ENER') THEN 'Energy' 
				ELSE
					CASE [PLCY_PROD_DEPT_NAME]
					WHEN 'Fronted Property' THEN 'General Property'
					WHEN 'Property' THEN 'General Property'
					WHEN 'Healthcare PL' THEN 'Healthcare'
					WHEN 'Professional Lines' THEN 'Professional Liability'
					WHEN 'European Errors and Omissions' THEN 'Professional Liability'
				ELSE [PLCY_PROD_DEPT_NAME]
				END
				END AS [Revised Product Department Name],
				CASE PLCY_PROD_DEPT_NAME 
					WHEN 'Energy' THEN 'PROPERTY'
					WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
					ELSE PLCY_PROD_GRP_NAME
				END AS [Product Group Name],
				BRKRGRP_CD AS [Broker Group Code],
				BRCH_GRP_NAME  AS [Branch Group],
				REPLACE(BRCH_GRP_NAME,'Uncoded','-9999') AS [Branch Group Code],
				branch_cd AS [Branch Code],
				brkr_cd AS [Broker Code],
				MONTH(accounting_period_date)  AS ClmReportMonth,
				YEAR(accounting_period_date)  AS ClmReportYear,
				DATEADD(dd,-1,DATEADD(m,1,(CAST(YEAR(DT_LOSS_FROM) AS VARCHAR(4))  +'-' + CAST(MONTH(DT_LOSS_FROM) AS VARCHAR(2)) +'-01')))  AS ClmAccidentDateLDOM,
				YEAR(DT_LOSS_FROM) AS ClmAccidentYear,
				MONTH(DT_LOSS_FROM) AS ClmAccidentMonth,
				DATEADD(dd,-1,DATEADD(m,1,rsclm.accounting_period_date))  AS ClmReportDateLDOM,
				SUM((CLM_PD_USD + CLM_RES_USD)) AS [Gross Loss & ALAE Incurred (USD)],
				RIGHT(ISNULL(LVL1_CAT_CD,''),4) + RIGHT(ISNULL(LVL2_CAT_CD,''),4) AS PropertyISOCode
			FROM 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW clm
				ON pol.BE_ID=clm.MSTR_PLCY_PARENT
			INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsclm
				ON clm.BE_ID = rsclm.CLM_SECT_OID
			INNER JOIN EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG amt_ret
				ON rsclm.AMOUNT_RETAINED_FLAG_OID = amt_ret.BE_ID
			WHERE
				PLCY_PROD_DEPT_NAME NOT IN ('-9999', 'Chubb Business', 'Lexington MGA' , 'Fronted Property')
				AND amt_ret.BE_NAME <> 'Retained'
				and amt_ret.END_DATE ='12/31/9999'
			GROUP BY
				CASE WHEN PLCY_LOB_CD IN ('ENER') THEN 'Energy' 
					ELSE
					CASE [PLCY_PROD_DEPT_NAME]
						WHEN 'Fronted Property' THEN 'General Property'
						WHEN 'Property' THEN 'General Property'
						WHEN 'Healthcare PL' THEN 'Healthcare'
						WHEN 'Professional Lines' THEN 'Professional Liability'
						WHEN 'European Errors and Omissions' THEN 'Professional Liability'
					ELSE [PLCY_PROD_DEPT_NAME]
					END
				END,
				CASE PLCY_PROD_DEPT_NAME 
					WHEN 'Energy' THEN 'PROPERTY'
					WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
					ELSE PLCY_PROD_GRP_NAME
				END,
				BRKRGRP_CD,
				BRCH_GRP_NAME,
				branch_cd,
				brkr_cd,
				MONTH(accounting_period_date),
				YEAR(accounting_period_date),
				DATEADD(dd,-1,DATEADD(m,1,(CAST(YEAR(DT_LOSS_FROM) AS VARCHAR(4))  +'-' + CAST(MONTH(DT_LOSS_FROM) AS VARCHAR(2)) +'-01'))) ,
				YEAR(DT_LOSS_FROM),
				MONTH(DT_LOSS_FROM),
				DATEADD(dd,-1,DATEADD(m,1,rsclm.accounting_period_date)),
				RIGHT(ISNULL(LVL1_CAT_CD,''),4) + RIGHT(ISNULL(LVL2_CAT_CD,''),4)
	
			/* Logic complete */	
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_lASt_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_lASt_processed_event_id,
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
            + CAST(@v_lASt_processed_event_id + 1 AS VARCHAR) + ' and '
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
			SELECT * FROM etl.dbo.error_log
    END CATCH	


