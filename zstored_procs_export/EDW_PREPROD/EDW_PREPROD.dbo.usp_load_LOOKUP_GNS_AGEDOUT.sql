-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GNS_AGEDOUT


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_GNS_AGEDOUT]
AS 
	/*************************************************************************************************************************************
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		28Sep2017	Carlos G.		Convertion to SP from a query that was ran manually by Tom Quinn
	**************************************************************************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;

	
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
			@vs_object_name VARCHAR(50) ,
			@vdtCloseDate DATETIME , 
			@vsAccountingPeriod VARCHAR(10) ,
			@vn_WrittenQuarterlySuretyTable_max_period VARCHAR(10) ,
			@vn_OutstandingQuarterlySuretyTable_max_period VARCHAR(10) ,
			@vdtProcessFromDate AS DATETIME ,
			@vdtProcessToDate AS DATETIME

	SET @vn_error  =  0
    SET @vs_process_name  =  OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed  =  0
    SET @vdt_process_start_datetime  =  CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
		/***********************************
		Get current data date
		************************************/
		SELECT @vdt_data_datetime  =  (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)

		/***********************************************************
		Get CloseDate for date prior to todays date
		************************************************************/

		SELECT	TOP 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END
		WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WHERE today  =  1)
		ORDER	BY CloseDate DESC
 
  		/******************************************************************************************************************
		Determine if it's the close day of the account period. If it's not will do nothing
		*******************************************************************************************************************/

		IF @vdtCloseDate <> @vdt_data_datetime - 1
		BEGIN
			SET @vs_user_message = 'It''s not the close date for ' + @vsAccountingPeriod + ' so LOOKUP_GNS_AGEDOUT will not be updated'
			GOTO ENDPROC----do not run the proc
		END

	---- =================================== Table build starts
    
	DECLARE @monthEndDate DATETIME ,
			@monthEndDateForAge DATETIME ,
			@accountingPeriod VARCHAR(20) ,
			@geniusMonthEnd VARCHAR(20);

	SET		@monthEndDate = @vdtCloseDate;
	SET		@accountingPeriod = '1' + SUBSTRING(CONVERT(VARCHAR, @vdtCloseDate, 12), 1, 4) 
	SET		@geniusMonthEnd = '1' + CONVERT(VARCHAR, @vdtCloseDate, 12);

	SET		@monthEndDateForAge = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@monthEndDate)+1,0))

	IF EXISTS ( SELECT  *
				FROM    Sandbox.dbo.sysobjects
                WHERE   name = 'LOOKUP_GNS_AGEDOUT' )
		DROP TABLE Sandbox.dbo.LOOKUP_GNS_AGEDOUT;

	SELECT 
	CONVERT(VARCHAR(50), BLCNCD) AS IssuingCompanyCode ,
			CONVERT(VARCHAR(50), BLMABN) COLLATE Latin1_General_CI_AI BranchCode ,
			CONVERT(VARCHAR(50), usb.BranchName) COLLATE Latin1_General_CI_AI BranchName ,
			CONVERT(VARCHAR(50), BLOZCD) COLLATE Latin1_General_CI_AI MajorAccType ,
			CONVERT(VARCHAR(50), BQS5TX) COLLATE Latin1_General_CI_AI MajorAccTypeText ,
			CONVERT(VARCHAR(50), BLO0CD) COLLATE Latin1_General_CI_AI MinorAcctType ,
			CONVERT(VARCHAR(50), E5SQTX) COLLATE Latin1_General_CI_AI Period ,
			CASE WHEN E5RXST = '1' THEN 'Cash'
				 WHEN E5RXST = '2' THEN 'Journal'
				 WHEN E5RXST = '3' THEN 'Premium'
				 WHEN E5RXST = '4' THEN 'Claim'
				 ELSE ''
			END AS JournalType ,
			'20' + SUBSTRING(E5SQTX, 1, 2) + '/' + RIGHT(E5SQTX, 2) COLLATE Latin1_General_CI_AI AccountingPeriod ,
			CONVERT(VARCHAR(50), BLMHCD) COLLATE Latin1_General_CI_AI AccountCode ,
			CONVERT(VARCHAR(50), E5N1CD) COLLATE Latin1_General_CI_AI CompanyCode ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(Company.NANANM, '')),',','') COLLATE Latin1_General_CI_AI CompanyName ,
			CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_CD) COLLATE Latin1_General_CI_AI ProductDepartmentCode ,
			CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_NAME) COLLATE Latin1_General_CI_AI ProductDepartmentName ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_CD) COLLATE Latin1_General_CI_AI LOBCode ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_NAME) COLLATE Latin1_General_CI_AI LOBName ,
			CONVERT(DATETIME, EDW_staging.dbo.udfOconv(MAICDT)) InceptionDate ,
			CONVERT(DATETIME, EDW_staging.dbo.udfOconv(MAEKDT)) ExpiryDate ,
			CONVERT(VARCHAR(50), ISNULL(FAFAMR, '')) COLLATE Latin1_General_CI_AI ClaimMasterRef ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(FAFATL, '')),',','') COLLATE Latin1_General_CI_AI ClaimName ,
			CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
				 WHEN E5TARI = '2' THEN 'Fully Allocated'
				 WHEN E5TARI = '3' THEN 'Partially Allocated'
				 WHEN E5TARI = '4' THEN 'Provisionally Allocated'
				 WHEN E5TARI = '5' THEN 'Pre-allocated'
			END AllocationStatus ,
			CONVERT(VARCHAR(50), ORIG_CURR_CD) COLLATE Latin1_General_CI_AI OriginalCurrencyCode ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQR),',','') COLLATE Latin1_General_CI_AI OurRef ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_CD, '')) COLLATE Latin1_General_CI_AI CededPolicyType ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_NAME, '')) COLLATE Latin1_General_CI_AI CededPolicyTypeName ,
			CONVERT(VARCHAR(50), E5TAQV) COLLATE Latin1_General_CI_AI AuditNo ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQS),',','') COLLATE Latin1_General_CI_AI OtherRef ,
			CONVERT(VARCHAR(50), LTRIM(RTRIM(maporf))) COLLATE Latin1_General_CI_AI PolicyNumber ,
			CONVERT(VARCHAR(50), E5TRRF) COLLATE Latin1_General_CI_AI TransactionType ,
			CASE WHEN E5TRRF IN ( 'CSH', 'JNL' ) THEN '02 Cash/Journal'
				 ELSE '01 Insurance'
			END AS TransactionGroup ,
			CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5SIDT)) DueDate ,
			CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5DJD1)) EntryDate ,
			CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5FGTD)) TransactionDate ,
			CONVERT(VARCHAR(50), E5S1NC) COLLATE Latin1_General_CI_AI ParticipantCode ,
			REPLACE(ISNULL(partname.NANANM, ''),',','') AS ParticipantName ,
			E5TARC - E5TARH - E5E5A7
			+ ( CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
					 ELSE 0
				END ) BalanceOriginal ,
			E5TARB - E5TARG - E5E5AB - E5E5A9
			+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL THEN allocs.allocamtUSD
					 ELSE 0
				END ) Balance ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
						ELSE prm.premium
				   END, 0) AS Premium ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' ) THEN 0
						ELSE prm.premium
				   END, 0) AS CededPremium ,
			ISNULL(comms.commission, 0) AS Commission ,
			DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT), @monthEndDate) + 1 NumberOfDaysAged ,
			CASE WHEN allocs.allocamtUSD IS NOT NULL THEN allocs.allocamtUSD
				 ELSE 0
			END AS AmountAllocatedPostDate ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default = '01/01/1900'
					  OR DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								  @monthEndDate) + 1 <= 30
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged0030 ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
					  AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								   @monthEndDate) + 1 BETWEEN 31
													  AND     60
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged3160 ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
					  AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								   @monthEndDate) + 1 BETWEEN 61
													  AND     90
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged6190 ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
					  AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								   @monthEndDate) + 1 BETWEEN 91
													  AND     120
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged91120 ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
					  AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								   @monthEndDate) + 1 BETWEEN 121
													  AND     150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged121150 ,
			CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
					  AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
								   @monthEndDate) + 1 > 150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD
							   ELSE 0
						  END )
				 ELSE 0
			END AS Aged0151,
			@monthEndDate AS MonthEndDate 
	INTO Sandbox.dbo.LOOKUP_GNS_AGEDOUT
	FROM    AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting
			LEFT OUTER JOIN AW_SRC.genius_extract.ZSE0DF00_StatisticsHeader ON e0e0cd = e5e0cd
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABLDF00_AccountMaster ON BLMPNB = E5MPNB
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABQDF00_MajorAccountType ON BLOZCD = BQOZCD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABRDF00_MinorAccountType ON BLO0CD = BRO0CD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name Company ON E5N1CD = Company.NANACD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name partname ON E5S1NC = partname.NANACD
			LEFT OUTER JOIN ( SELECT    M4MINB ,
										M4MQNB ,
										M4CNCD company ,
										M4B314 allocamtUSD ,
										M4B312 allocamtORIG
							  FROM      AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount
							  WHERE     M4B320 > @geniusMonthEnd
							) allocs ON allocs.company = e5cncd
										AND allocs.M4MINB = e5minb
			LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = E5M1CD COLLATE database_default
																  AND moc.END_DATE = '12/31/9999'
			LEFT OUTER JOIN AW_SRC.genius_extract.ZUMADF00_Master ON E5MANU = MAMANU
																  AND E5MASE = mamase
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS premium ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
							  WHERE     E3AMCD = 'prm'
							  GROUP BY  E3E0CD ,
										E3E6CD
							) prm ON E5E0CD = prm.E3E0CD
									 AND E5E6CD = prm.E3E6CD
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS commission ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
										INNER JOIN AW_SRC.genius_extract.ICRUREP_INCASRevenueCode ON IAAMCD = E3AMCD
							  WHERE     IAEXFG = 'Y'
							  GROUP BY  E3E0CD ,
										E3E6CD
							) comms ON E5E0CD = comms.E3E0CD
									   AND E5E6CD = comms.E3E6CD
			LEFT OUTER JOIN edw_staging.dbo._USBranchMappings usb ON usb.Branch = BLMABN
			LEFT OUTER JOIN ( SELECT DISTINCT
										mp.plcy_nbr ,
										PLCY_PROD_DEPT_NAME ,
										plcy_prod_dept_cd ,
										PLCY_LOB_CD ,
										PLCY_LOB_NAME
							  FROM      EDW_PREPROD.dbo.map_policy_direct mp
										INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
							  WHERE     attp.POLICY_SOURCE = 'GENIUS'
							) mpd ON MAPORF COLLATE database_default = mpd.PLCY_NBR
			LEFT OUTER JOIN ( SELECT DISTINCT
										G0E0CD ,
										fafamr ,
										fafatl
							  FROM      AW_SRC.genius_extract.ZKG0DF00_ClaimTransHeader
										LEFT OUTER JOIN AW_SRC.genius_extract.ZKFADF00_ClaimMaster ON g0fano = FAFANO
							) clm ON clm.G0E0CD = E0E0CD
			LEFT OUTER JOIN ( SELECT DISTINCT
										plcy_nbr ,
										plcy_type_name ,
										plcy_type_cd
							  FROM      edw_preprod.dbo.MAP_POLICY_RI
							) mpr ON mpr.plcy_nbr = LTRIM(RTRIM(E5TAQR)) COLLATE database_default
	WHERE   1 = 1
			AND BLOZCD <> 'P&L'
			AND BLO0CD <> 'BNK'
			AND BLMHCD <> 'WOFF'
			AND BLO0CD = 'RI'
			AND E5SQTX <= @accountingPeriod
			AND ( E5TARB - E5TARG - E5E5AB - E5E5A9
				  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
						   THEN allocs.allocamtUSD
						   ELSE 0
					  END ) ) <> 0

---- =================================== Table build ends

		/*Gather info for etl_controller*/
			
		SET		@vn_last_processed_event_id  =  SCOPE_IDENTITY()
		SELECT  @vn_max_event_id  =  ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)

		SET @vs_user_message  =  'LOOKUP_GNS_AGEDOUT for ' + @vsAccountingPeriod + ' have been loaded'

	ENDPROC:

		SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP
                                         
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller 
				@ps_process_name  =  @vs_process_name,
				@pn_rows_processed  =  @vn_rows_processed,
				@pdt_data_datetime  =  @vdt_data_datetime,
				@pdt_process_start_datetime  =  @vdt_process_start_datetime,
				@pdt_process_end_datetime  =  @vdt_process_end_datetime,
				@pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
				@pn_max_processed_event_id  =  @vn_max_event_id						
						
		COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        SET @vs_user_message  =  'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name  =  @vs_process_name,
            @pn_rows_processed  =  @vn_rows_processed,
            @pdt_process_start_datetime  =  @vdt_process_start_datetime,
            @pdt_data_datetime  =  @vdt_data_datetime,
            @pdt_process_end_datetime  =  @vdt_process_end_datetime,
            @pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
            @pn_max_processed_event_id  =  @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name  =  @vs_process_name,
            @object_name  =  @vs_object_name, @user_message  =  @vs_user_message,
            @status  =  0, @remedy  =  'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message  =  ERROR_MESSAGE() ;
        SET @vn_error_severity  =  ERROR_SEVERITY() ;
        SET @vn_error_state  =  ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

