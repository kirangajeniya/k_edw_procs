-- Database: ETL
-- Schema: netezza
-- Procedure: Run_NZ_Checks

--EXEC netezza.Run_NZ_Checks
CREATE PROCEDURE netezza.Run_NZ_Checks
AS /*****************************************************************************
	**		Name:	netezza.Run_NZ_Checks
	**		Desc:	This procedure is called at the end of the Netezza load package.
	**          It waits until all NZ packages have completed, and then gets and
	**          compares NZ rowcounts and audit values to the EDW values.
  **
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    05/30/17    Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #3589, Jira #: SD-2720, CCB #: 8707
	******************************************************************************/

    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50) ,
        @WarningMessage VARCHAR(200) ,
        @vs_server_domain AS VARCHAR(50) ,
        @vs_server_name AS VARCHAR(50) ,
        @MonthEndPlusDay INT

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    SET @vs_server_domain = ( SELECT    domain
                              FROM      etl.support.server_domain
                            )

    BEGIN TRY
				
				DECLARE @EDW_BUILD_DATE VARCHAR(50)
				
				--This is the data date of the most recently completed buiild
				SELECT @EDW_BUILD_DATE = etlData FROM edw_staging.dbo.[_ETLControl] WHERE etlKey = 'Build_Date'
        --SET @EDW_BUILD_DATE = 'May 30 2017 12:00AM'
        -- Get the build dates of the daily NZ packages
        -- We want them all to have the same date as EDW - which will indicate
        -- they have all completed - before we move on.
        
        -- Loop through the list, waiting for each to complete, wait a maximum of 45 minutes before failing
        DECLARE @time_waiting INT = 0;
        
        DECLARE @Min_Package_Build_date DATETIME       
        
        --just get the dates of the non-IBNR jobs
        WHILE ((SELECT MIN(CAST(EDW_Build_date AS DATETIME)) FROM netezza.PackageLoadLog
                WHERE JobName IN ('etl.netezza', 'etl.netezza.ATT_COV_EDW', 'etl.netezza.ATT_PLCY_EDW'
                , 'etl.netezza.ATT_PLCY_SECT_DET_EDW', 'etl.netezza.MAP_POLICY_DIRECT')) != CAST(@EDW_BUILD_DATE AS DATETIME))
        BEGIN
          IF @time_waiting > 45
          BEGIN
            SET @WarningMessage = 'Waited too long for NZ load packages to complete.';
            RAISERROR(@WarningMessage, 16, 1);
            BREAK;
          END
          ELSE
          BEGIN
            WAITFOR DELAY '00:01:00';
            SET @time_waiting = DATEDIFF(MINUTE, @vdt_process_start_datetime, GETDATE());
          END
        END

				--Get rowcounts of NZ tables	
				
				--The linked server name and database will be different on uat and production                            
				DECLARE @LinkedServerName NVARCHAR(20) = ''
				DECLARE @NZDatabaseName NVARCHAR(20) = ''
				DECLARE @LinkedServerQuery NVARCHAR(MAX) = ''
				DECLARE @UpdateQuery NVARCHAR(MAX) = ''
				
				IF (@vs_server_domain = 'UAT')
				BEGIN
					SET @LinkedServerName = 'NZUAT'
					SET @NZDatabaseName = 'EDW_UAT_LOAD'
				END
				
				IF (@vs_server_domain = 'PRD')
				BEGIN
					SET @LinkedServerName = 'NZPROD'
					SET @NZDatabaseName = 'EDW_PROD_LOAD'
				END
				
        SET @LinkedServerQuery = 'SELECT NZ_ROW_COUNT FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT COUNT(*) AS NZ_ROW_COUNT FROM '+ @NZDatabaseName

        -- start of table rowcount updates
        SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts
        SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."aao_cat_model_locations"''))
        WHERE TABLE_NAME = ''aao_cat_model_locations''
        AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''
        
        --SELECT @UpdateQuery
        EXEC sp_executesql @UpdateQuery


        SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."accumulation_locations"'')) WHERE TABLE_NAME = ''accumulation_locations'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
        
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."accumulation_policies"'')) WHERE TABLE_NAME = ''accumulation_policies'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."AppSettings"'')) WHERE TABLE_NAME = ''AppSettings'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery

SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_AMOUNT_RETAINED_FLAG"'')) WHERE TABLE_NAME = ''ATT_AMOUNT_RETAINED_FLAG'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_AMOUNT_RETAINED_FLAG_EDW"'')) WHERE TABLE_NAME = ''ATT_AMOUNT_RETAINED_FLAG_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_ASSRD"'')) WHERE TABLE_NAME = ''ATT_ASSRD'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_ASSRD_EDW"'')) WHERE TABLE_NAME = ''ATT_ASSRD_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_BRKR"'')) WHERE TABLE_NAME = ''ATT_BRKR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_BRKR_CONT"'')) WHERE TABLE_NAME = ''ATT_BRKR_CONT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_BRKR_CONT_EDW"'')) WHERE TABLE_NAME = ''ATT_BRKR_CONT_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_BRKR_EDW"'')) WHERE TABLE_NAME = ''ATT_BRKR_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_CLAIM_PAYMENT_AUTHORI"'')) WHERE TABLE_NAME = ''ATT_CLAIM_PAYMENT_AUTHORI'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_CLAIM_PAYMENT_AUTHORI_EDW"'')) WHERE TABLE_NAME = ''ATT_CLAIM_PAYMENT_AUTHORI_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_CNTRCT_SEC"'')) WHERE TABLE_NAME = ''ATT_CNTRCT_SEC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_CONTRACT"'')) WHERE TABLE_NAME = ''ATT_CONTRACT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_COV"'')) WHERE TABLE_NAME = ''ATT_COV'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_COV_EDW"'')) WHERE TABLE_NAME = ''ATT_COV_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_INSRD_EDW"'')) WHERE TABLE_NAME = ''ATT_INSRD_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_NYFTZ"'')) WHERE TABLE_NAME = ''ATT_NYFTZ'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_NYFTZ_EDW"'')) WHERE TABLE_NAME = ''ATT_NYFTZ_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PART_EDW"'')) WHERE TABLE_NAME = ''ATT_PART_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PLCY_AFFILIATE_EDW"'')) WHERE TABLE_NAME = ''ATT_PLCY_AFFILIATE_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PLCY_EDW"'')) WHERE TABLE_NAME = ''ATT_PLCY_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PLCY_SECT_DET"'')) WHERE TABLE_NAME = ''ATT_PLCY_SECT_DET'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PLCY_SECT_DET_EDW"'')) WHERE TABLE_NAME = ''ATT_PLCY_SECT_DET_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PREALLOCATION_GROUP"'')) WHERE TABLE_NAME = ''ATT_PREALLOCATION_GROUP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PREALLOCATION_GROUP_EDW"'')) WHERE TABLE_NAME = ''ATT_PREALLOCATION_GROUP_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_PROD_GRP"'')) WHERE TABLE_NAME = ''ATT_PROD_GRP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_REV_CD"'')) WHERE TABLE_NAME = ''ATT_REV_CD'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_REV_CD_EDW"'')) WHERE TABLE_NAME = ''ATT_REV_CD_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_CTRY"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_CTRY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_CTRY_EDW"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_CTRY_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_REG"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_REG'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_REG_EDW"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_REG_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_ST"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_ST'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_RISK_LOC_ST_EDW"'')) WHERE TABLE_NAME = ''ATT_RISK_LOC_ST_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ATT_UL_CARRIER_EDW"'')) WHERE TABLE_NAME = ''ATT_UL_CARRIER_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."business_glossary"'')) WHERE TABLE_NAME = ''business_glossary'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."CanadaProvinceTaxRate"'')) WHERE TABLE_NAME = ''CanadaProvinceTaxRate'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."claim_trans"'')) WHERE TABLE_NAME = ''claim_trans'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."currency"'')) WHERE TABLE_NAME = ''currency'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DirectL1Mapping"'')) WHERE TABLE_NAME = ''DirectL1Mapping'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DirectL2Mapping"'')) WHERE TABLE_NAME = ''DirectL2Mapping'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DirectL3Mapping"'')) WHERE TABLE_NAME = ''DirectL3Mapping'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DirectL6Mapping"'')) WHERE TABLE_NAME = ''DirectL6Mapping'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."L4Mapping"'')) WHERE TABLE_NAME = ''L4Mapping'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Currency"'')) WHERE TABLE_NAME = ''Currency'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."dragon_gross_earnings_detail"'')) WHERE TABLE_NAME = ''dragon_gross_earnings_detail'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DRG_MVD_DW_CITY_STATE_ZIP_COUNTY_SUBSET"'')) WHERE TABLE_NAME = ''DRG_MVD_DW_CITY_STATE_ZIP_COUNTY_SUBSET'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."DRG_V_DW_EXPOSURES"'')) WHERE TABLE_NAME = ''DRG_V_DW_EXPOSURES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."EDW_TIRS_ROE"'')) WHERE TABLE_NAME = ''EDW_TIRS_ROE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."EdwLineOfBusiness"'')) WHERE TABLE_NAME = ''EdwLineOfBusiness'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."EdwSegment"'')) WHERE TABLE_NAME = ''EdwSegment'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ERNUpdates"'')) WHERE TABLE_NAME = ''ERNUpdates'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."GravityTerrorismPremium"'')) WHERE TABLE_NAME = ''GravityTerrorismPremium'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."hongkong_treaty"'')) WHERE TABLE_NAME = ''hongkong_treaty'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ActuarialLob"'')) WHERE TABLE_NAME = ''ActuarialLob'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Adjustments_Qtr"'')) WHERE TABLE_NAME = ''Adjustments_Qtr'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Adjustments_Qtr_INT_CAT"'')) WHERE TABLE_NAME = ''Adjustments_Qtr_INT_CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Adjustments_Qtr_US_CAT"'')) WHERE TABLE_NAME = ''Adjustments_Qtr_US_CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."AllocationSource"'')) WHERE TABLE_NAME = ''AllocationSource'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."CededPolicy"'')) WHERE TABLE_NAME = ''CededPolicy'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Country"'')) WHERE TABLE_NAME = ''Country'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."FinProdGroup"'')) WHERE TABLE_NAME = ''FinProdGroup'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LossPick"'')) WHERE TABLE_NAME = ''LossPick'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."OnShoreFlag"'')) WHERE TABLE_NAME = ''OnShoreFlag'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Participant"'')) WHERE TABLE_NAME = ''Participant'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."PolicySource"'')) WHERE TABLE_NAME = ''PolicySource'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Region"'')) WHERE TABLE_NAME = ''Region'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."StateCode"'')) WHERE TABLE_NAME = ''StateCode'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."stg_ADJ_Cat_Cover"'')) WHERE TABLE_NAME = ''stg_ADJ_Cat_Cover'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."SunT1Code"'')) WHERE TABLE_NAME = ''SunT1Code'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."SunT2Code"'')) WHERE TABLE_NAME = ''SunT2Code'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TransactionASLOB"'')) WHERE TABLE_NAME = ''TransactionASLOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TransactionBranch"'')) WHERE TABLE_NAME = ''TransactionBranch'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TransactionInsurer"'')) WHERE TABLE_NAME = ''TransactionInsurer'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TransactionLob"'')) WHERE TABLE_NAME = ''TransactionLob'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."ULAE_Monthly_SunGL_Staging"'')) WHERE TABLE_NAME = ''ULAE_Monthly_SunGL_Staging'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalClaims"'')) WHERE TABLE_NAME = ''InternationalClaims'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalPolicyPremium"'')) WHERE TABLE_NAME = ''InternationalPolicyPremium'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalRiskCasualty"'')) WHERE TABLE_NAME = ''InternationalRiskCasualty'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalRiskMarine"'')) WHERE TABLE_NAME = ''InternationalRiskMarine'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalRiskProperty"'')) WHERE TABLE_NAME = ''InternationalRiskProperty'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."InternationalRiskSmallMediumEnterprises"'')) WHERE TABLE_NAME = ''InternationalRiskSmallMediumEnterprises'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LLOYDS_PERMITTED_RISK_CODES"'')) WHERE TABLE_NAME = ''LLOYDS_PERMITTED_RISK_CODES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LLOYDS_UNDERWRITER_AUTHORITY"'')) WHERE TABLE_NAME = ''LLOYDS_UNDERWRITER_AUTHORITY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_ACCOUNTCODE_SPLIT"'')) WHERE TABLE_NAME = ''LOOKUP_ACCOUNTCODE_SPLIT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_ACCT_CODE"'')) WHERE TABLE_NAME = ''LOOKUP_ACCT_CODE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_AD_USERS"'')) WHERE TABLE_NAME = ''LOOKUP_AD_USERS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_AIG_CLAIMS_ASLOBS"'')) WHERE TABLE_NAME = ''LOOKUP_AIG_CLAIMS_ASLOBS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_ASSUMED_COMMISSION_ICP"'')) WHERE TABLE_NAME = ''LOOKUP_ASSUMED_COMMISSION_ICP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_ASSURED"'')) WHERE TABLE_NAME = ''LOOKUP_ASSURED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_AVIATION_POLICY"'')) WHERE TABLE_NAME = ''LOOKUP_AVIATION_POLICY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_AVIATION_SECTION"'')) WHERE TABLE_NAME = ''LOOKUP_AVIATION_SECTION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BD_REGIONS"'')) WHERE TABLE_NAME = ''LOOKUP_BD_REGIONS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BILLING_DATA"'')) WHERE TABLE_NAME = ''LOOKUP_BILLING_DATA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BINDER_GENIUS"'')) WHERE TABLE_NAME = ''LOOKUP_BINDER_GENIUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BINDER_OB"'')) WHERE TABLE_NAME = ''LOOKUP_BINDER_OB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BLACKROCK"'')) WHERE TABLE_NAME = ''LOOKUP_BLACKROCK'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BLACKROCK_DB_TICKER"'')) WHERE TABLE_NAME = ''LOOKUP_BLACKROCK_DB_TICKER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BRKGRP_BRKNM"'')) WHERE TABLE_NAME = ''LOOKUP_BRKGRP_BRKNM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER"'')) WHERE TABLE_NAME = ''LOOKUP_BROKER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER_GROUP"'')) WHERE TABLE_NAME = ''LOOKUP_BROKER_GROUP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BRKGRP_BRKNM' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.dbo.LOOKUP_BRKGRP_BRKNM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.dbo.LOOKUP_BROKER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER_GROUP' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.dbo.LOOKUP_BROKER_GROUP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_broker_group' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.legacy.lookup_broker_group'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_UA' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.dbo.LOOKUP_UA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER_US"'')) WHERE TABLE_NAME = ''LOOKUP_BROKER_US'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_UW' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM AW_EDW.dbo.LOOKUP_UW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_BROKER_ZONE"'')) WHERE TABLE_NAME = ''LOOKUP_BROKER_ZONE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CASUALTY_LIMITS"'')) WHERE TABLE_NAME = ''LOOKUP_CASUALTY_LIMITS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CEAR"'')) WHERE TABLE_NAME = ''LOOKUP_CEAR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CEDED_POLICY_NAME_NUMBER_TYPE"'')) WHERE TABLE_NAME = ''LOOKUP_CEDED_POLICY_NAME_NUMBER_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_ACTIONCODE"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_ACTIONCODE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_CAUSEOFLOSS"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_CAUSEOFLOSS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_CESSIONS"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_CESSIONS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_COUNTS"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_COUNTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_CREATOR"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_CREATOR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_HANDLER"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_HANDLER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_HANDLER_EMAIL"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_HANDLER_EMAIL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_LEVEL1CAT"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_LEVEL1CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_LEVEL2CAT"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_LEVEL2CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_SOURCE"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_SOURCE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_STATUS"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_STATUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_STORM"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_STORM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_TEAM"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_TEAM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CLAIM_TYPE"'')) WHERE TABLE_NAME = ''LOOKUP_CLAIM_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_COMMISSION_ICP"'')) WHERE TABLE_NAME = ''LOOKUP_COMMISSION_ICP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_COMPANY_CLEANSED"'')) WHERE TABLE_NAME = ''LOOKUP_COMPANY_CLEANSED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CONDUCT_RISK"'')) WHERE TABLE_NAME = ''LOOKUP_CONDUCT_RISK'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_COUNTRY"'')) WHERE TABLE_NAME = ''LOOKUP_COUNTRY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_Assured_CLEANSED"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_Assured_CLEANSED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_ASSURED_COUNTS_AMTS"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_ASSURED_COUNTS_AMTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_Broker_CLEANSED"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_Broker_CLEANSED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_BROKER_MAPS"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_BROKER_MAPS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_ORIGBRK_COUNTS_AMTS"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_ORIGBRK_COUNTS_AMTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_ORIGBroker_CLEANSED"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_ORIGBroker_CLEANSED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_POL_COUNTS_AMOUNTS"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_POL_COUNTS_AMOUNTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_STATUS_MAP"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_STATUS_MAP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CRM_UW_OWNER_MAP"'')) WHERE TABLE_NAME = ''LOOKUP_CRM_UW_OWNER_MAP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_CURRENT_PRIOR"'')) WHERE TABLE_NAME = ''LOOKUP_CURRENT_PRIOR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DARWIN_ADMITTED_STATES"'')) WHERE TABLE_NAME = ''LOOKUP_DARWIN_ADMITTED_STATES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DARWIN_CEDED_ADJUSTMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_DARWIN_CEDED_ADJUSTMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA"'')) WHERE TABLE_NAME = ''LOOKUP_DBA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA_EMPLOYEE_CONC"'')) WHERE TABLE_NAME = ''LOOKUP_DBA_EMPLOYEE_CONC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA_EXPOSURE_RATING"'')) WHERE TABLE_NAME = ''LOOKUP_DBA_EXPOSURE_RATING'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA_LOCATIONS_SITES"'')) WHERE TABLE_NAME = ''LOOKUP_DBA_LOCATIONS_SITES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA_PREMIUMS"'')) WHERE TABLE_NAME = ''LOOKUP_DBA_PREMIUMS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DBA_REMUNERATION"'')) WHERE TABLE_NAME = ''LOOKUP_DBA_REMUNERATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_deduction_rates_by_year"'')) WHERE TABLE_NAME = ''lookup_deduction_rates_by_year'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_dragon_auto_renewal"'')) WHERE TABLE_NAME = ''lookup_dragon_auto_renewal'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_dragon_auto_renewal_goal_tracking"'')) WHERE TABLE_NAME = ''lookup_dragon_auto_renewal_goal_tracking'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_dragon_auto_renewal_kick_out"'')) WHERE TABLE_NAME = ''lookup_dragon_auto_renewal_kick_out'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_AWAC_CLAIMANT_LOG"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_AWAC_CLAIMANT_LOG'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_CLAIM_CONTACT"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_CLAIM_CONTACT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_CLAIM_DIARY"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_CLAIM_DIARY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_CLAIM_LITIGATION"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_CLAIM_LITIGATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_CLAIM_LITIGATION_TYPES"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_CLAIM_LITIGATION_TYPES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_COMPANY"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_COMPANY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_DW_TREATY_LAYER_RATIOS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_DW_TREATY_LAYER_RATIOS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_FAC_POLICIES"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_FAC_POLICIES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_IVOS_USERS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_IVOS_USERS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_MARKETCAP"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_MARKETCAP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_MASTER_ACCOUNT"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_MASTER_ACCOUNT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_OPEN_QUOTE"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_OPEN_QUOTE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_PARTNER"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_PARTNER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_ALTERIS_WINE"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_ALTERIS_WINE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_CASUALTY"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_CASUALTY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_DEDUCTIBLE"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_DEDUCTIBLE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_FORMS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_FORMS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_PROPERTY_SUBLIMITS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_PROPERTY_SUBLIMITS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_SIR"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_SIR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_POLICY_VENTURE_COUNTRYCLUB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_PRODUCER_DIST_DESIGNATION"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_PRODUCER_DIST_DESIGNATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_PROPERTY_SURPLUS_LINES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_RI_TREATY"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_RI_TREATY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_COMPANY_AGREEMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_COMPANY_AGREEMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_POLICY"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_POLICY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_POLICY_DAILY_VALUES"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_POLICY_DAILY_VALUES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_PRODUCER_AGREEMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_PRODUCER_AGREEMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_WIP"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_WIP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_SURETY_WIP_JOB"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_SURETY_WIP_JOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_dragon_transactions"'')) WHERE TABLE_NAME = ''lookup_dragon_transactions'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_TREATY_PARTICIPANTS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_TREATY_PARTICIPANTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_DRAGON_UNDERLYING_LAYERS"'')) WHERE TABLE_NAME = ''LOOKUP_DRAGON_UNDERLYING_LAYERS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_EXPOSURE_TYPE"'')) WHERE TABLE_NAME = ''LOOKUP_EXPOSURE_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_FINEOS_CLAIM_INFORMATION"'')) WHERE TABLE_NAME = ''LOOKUP_FINEOS_CLAIM_INFORMATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_FINEOS_CLAIM_TASKS"'')) WHERE TABLE_NAME = ''LOOKUP_FINEOS_CLAIM_TASKS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_FX_RATES"'')) WHERE TABLE_NAME = ''LOOKUP_FX_RATES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_BANK_TRANSACTIONS"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_BANK_TRANSACTIONS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_CURRENCYRATES"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_CURRENCYRATES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_INDUSTRY_CLASS"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_INDUSTRY_CLASS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_INVOICE_DETAILS"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_INVOICE_DETAILS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_MAINT_DEDUCTIBLE"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_MAINT_DEDUCTIBLE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_REINSURANCE_LIMITS"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_REINSURANCE_LIMITS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GENIUS_SECURITY_FULL"'')) WHERE TABLE_NAME = ''LOOKUP_GENIUS_SECURITY_FULL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GNS_AGEDIN"'')) WHERE TABLE_NAME = ''LOOKUP_GNS_AGEDIN'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_GNS_PAYMENT_LEDGER"'')) WHERE TABLE_NAME = ''LOOKUP_GNS_PAYMENT_LEDGER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_INSURER"'')) WHERE TABLE_NAME = ''LOOKUP_INSURER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_JOURNAL_NBR"'')) WHERE TABLE_NAME = ''LOOKUP_JOURNAL_NBR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LAST_ALLOCDATE"'')) WHERE TABLE_NAME = ''LOOKUP_LAST_ALLOCDATE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_CLAIM"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_CLAIM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_GENIUS_CASH"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_GENIUS_CASH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_OPENBOX"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_OPENBOX'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_OPENBOX_MONTHLY"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_OPENBOX_MONTHLY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_POLICY_DEBT"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_POLICY_DEBT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_SIGNINGS"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_SIGNINGS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_TIRS_CASH"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_TIRS_CASH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_LLOYDS_TYPEOFSUBCLASS"'')) WHERE TABLE_NAME = ''LOOKUP_LLOYDS_TYPEOFSUBCLASS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_MC0201B"'')) WHERE TABLE_NAME = ''LOOKUP_MC0201B'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_MONTH_END"'')) WHERE TABLE_NAME = ''LOOKUP_MONTH_END'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_NAME_INVOLVEMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_NAME_INVOLVEMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_NZMGA"'')) WHERE TABLE_NAME = ''LOOKUP_NZMGA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_OPERATING_EXPENSES_1"'')) WHERE TABLE_NAME = ''LOOKUP_OPERATING_EXPENSES_1'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PARTICIPATION"'')) WHERE TABLE_NAME = ''LOOKUP_PARTICIPATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PL_RENEWAL_PROSPECTING_RESULTS"'')) WHERE TABLE_NAME = ''LOOKUP_PL_RENEWAL_PROSPECTING_RESULTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PML"'')) WHERE TABLE_NAME = ''LOOKUP_PML'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_ADDITIONAL_DETAILS"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_ADDITIONAL_DETAILS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_ASSURED_ADDRESS"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_ASSURED_ADDRESS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_ASSURED_EXCHANGE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_ASSURED_EXCHANGE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_AUTH"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_AUTH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_BRANCH"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_BRANCH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_BRANCH_GRP_BRANCH"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_BRANCH_GRP_BRANCH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_CERTAINTY"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_CERTAINTY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_CERTAINTY_DATES"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_CERTAINTY_DATES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_CONTACTS"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_CONTACTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_COVERAGE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_COVERAGE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_COVERAGE_TYPE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_COVERAGE_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_EO_HISTORICAL"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_EO_HISTORICAL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_FRAMEWRX"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_FRAMEWRX'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_FRAMEWRX_VENDOR"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_FRAMEWRX_VENDOR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_IBNR"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_IBNR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_ISSUANCE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_ISSUANCE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_LOB"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_NOTES"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_NOTES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_PROD_GRP"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_PROD_GRP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_PROD_GRP_LOB"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_PROD_GRP_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_SECTION"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_SECTION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_SOURCE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_SOURCE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_Policy_Specific_Address"'')) WHERE TABLE_NAME = ''LOOKUP_Policy_Specific_Address'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_SPECIFIC_REVENUE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_SPECIFIC_REVENUE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_STATE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_STATE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_STATUS"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_STATUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_SUBPRODUCT"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_SUBPRODUCT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_TYPE"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_POLICY_UWFLAGS"'')) WHERE TABLE_NAME = ''LOOKUP_POLICY_UWFLAGS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCER_CLAIMS"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCER_CLAIMS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCER_EARNINGS"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCER_EARNINGS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCER_GWP"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCER_GWP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCER_IBNR"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCER_IBNR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCT"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCT_DEPT"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCT_DEPT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PRODUCT_DEPT_LOB"'')) WHERE TABLE_NAME = ''LOOKUP_PRODUCT_DEPT_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PROFITABILITY"'')) WHERE TABLE_NAME = ''LOOKUP_PROFITABILITY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PROFITABILITY_PROP"'')) WHERE TABLE_NAME = ''LOOKUP_PROFITABILITY_PROP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PROPERTY_ATTACHMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_PROPERTY_ATTACHMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_PROPERTY_PERILS"'')) WHERE TABLE_NAME = ''LOOKUP_PROPERTY_PERILS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_REASSURED"'')) WHERE TABLE_NAME = ''LOOKUP_REASSURED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RECOVERABLE_ADJUSTMENTS"'')) WHERE TABLE_NAME = ''LOOKUP_RECOVERABLE_ADJUSTMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RECOVERABLES_BASE"'')) WHERE TABLE_NAME = ''LOOKUP_RECOVERABLES_BASE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RECOVERABLES_CEDEDPRM"'')) WHERE TABLE_NAME = ''LOOKUP_RECOVERABLES_CEDEDPRM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RECOVERABLES_UNALLOCATED1"'')) WHERE TABLE_NAME = ''LOOKUP_RECOVERABLES_UNALLOCATED1'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_REINS_DESIGNATION_1"'')) WHERE TABLE_NAME = ''LOOKUP_REINS_DESIGNATION_1'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_REINS_DESIGNATION_2"'')) WHERE TABLE_NAME = ''LOOKUP_REINS_DESIGNATION_2'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RELATED_POLICIES"'')) WHERE TABLE_NAME = ''LOOKUP_RELATED_POLICIES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RENEWAL_BUSINESS"'')) WHERE TABLE_NAME = ''LOOKUP_RENEWAL_BUSINESS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RISK_LOCATION"'')) WHERE TABLE_NAME = ''LOOKUP_RISK_LOCATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RISKMGT_BASE"'')) WHERE TABLE_NAME = ''LOOKUP_RISKMGT_BASE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RISKMGT_KB"'')) WHERE TABLE_NAME = ''LOOKUP_RISKMGT_KB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RISKMGT_RENTPURCH"'')) WHERE TABLE_NAME = ''LOOKUP_RISKMGT_RENTPURCH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RISKMGT_SER"'')) WHERE TABLE_NAME = ''LOOKUP_RISKMGT_SER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_RPII_NO_LONGER_RELATED"'')) WHERE TABLE_NAME = ''LOOKUP_RPII_NO_LONGER_RELATED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_slip_policies"'')) WHERE TABLE_NAME = ''lookup_slip_policies'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_SOLVENCY2_ZONES"'')) WHERE TABLE_NAME = ''LOOKUP_SOLVENCY2_ZONES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ADMITTED_STATES_NEW"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ADMITTED_STATES_NEW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ASLOB"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ASLOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_FIXED_VALUES"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_FIXED_VALUES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_HISTORIC_BY_ASLOB"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_HISTORIC_BY_ASLOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_HISTORICAL_BY_ASLOB_QTR"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_HISTORICAL_BY_ASLOB_QTR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ISO_ISS_PRODUCT"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ISO_ISS_PRODUCT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ISO_NAIC_MAPPING"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ISO_NAIC_MAPPING'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ISS_CATEGORIES"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ISS_CATEGORIES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_PAGE14_HISTORIC"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_PAGE14_HISTORIC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_POOL_PERCENT"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_POOL_PERCENT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_TEXAS_TOWN_COUNTY"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_TEXAS_TOWN_COUNTY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_VALUES"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_VALUES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STAT_ZIPCODES"'')) WHERE TABLE_NAME = ''LOOKUP_STAT_ZIPCODES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_STORM_REPORT"'')) WHERE TABLE_NAME = ''LOOKUP_STORM_REPORT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIME_PERIOD"'')) WHERE TABLE_NAME = ''LOOKUP_TIME_PERIOD'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACCT_LOBS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACCT_LOBS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACCT_UEPR_LOB"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACCT_UEPR_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACT_OVERRIDES"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACT_OVERRIDES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACT_RPT_PATT_OVERRIDES"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACT_RPT_PATT_OVERRIDES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACT_SUBDEPT_AGE"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACT_SUBDEPT_AGE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_ACT_SUBDEPT_ELR"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_ACT_SUBDEPT_ELR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_AUDIT"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_AUDIT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_CATS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_CATS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_CLAIM_COUNTS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_CLAIM_COUNTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_CLM_QTR_COUNTS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_CLM_QTR_COUNTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_CLM_QTR_COUNTS_BASE"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_CLM_QTR_COUNTS_BASE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_DOC_CHECK"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_DOC_CHECK'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_LOSSDESC"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_LOSSDESC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_REPORT_OFFICE"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_REPORT_OFFICE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_SECTION_LOBS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_SECTION_LOBS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_T9_CODES"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_T9_CODES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_TIRS_USERS"'')) WHERE TABLE_NAME = ''LOOKUP_TIRS_USERS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."lookup_tradecredit_withfx"'')) WHERE TABLE_NAME = ''lookup_tradecredit_withfx'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_UA"'')) WHERE TABLE_NAME = ''LOOKUP_UA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_US_BUSINESSTYPE"'')) WHERE TABLE_NAME = ''LOOKUP_US_BUSINESSTYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_US_CLAIM_METRICS"'')) WHERE TABLE_NAME = ''LOOKUP_US_CLAIM_METRICS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_US_CLAIM_METRICS_ALL"'')) WHERE TABLE_NAME = ''LOOKUP_US_CLAIM_METRICS_ALL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_UW"'')) WHERE TABLE_NAME = ''LOOKUP_UW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_XOL_MEASURES"'')) WHERE TABLE_NAME = ''LOOKUP_XOL_MEASURES'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_XOL_MEASURES_STAT"'')) WHERE TABLE_NAME = ''LOOKUP_XOL_MEASURES_STAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_XOL_STAT_PARTICIPANT"'')) WHERE TABLE_NAME = ''LOOKUP_XOL_STAT_PARTICIPANT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."LOOKUP_ZONA_DATA"'')) WHERE TABLE_NAME = ''LOOKUP_ZONA_DATA'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_AAO_BRANCH_GROUP"'')) WHERE TABLE_NAME = ''MAP_AAO_BRANCH_GROUP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_AAO_BROKER_ADDITIONAL_DETAILS"'')) WHERE TABLE_NAME = ''MAP_AAO_BROKER_ADDITIONAL_DETAILS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_AAO_BROKER_SEGMENT"'')) WHERE TABLE_NAME = ''MAP_AAO_BROKER_SEGMENT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_AAO_BROKER_TYPE"'')) WHERE TABLE_NAME = ''MAP_AAO_BROKER_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ACCT_MSTR"'')) WHERE TABLE_NAME = ''MAP_ACCT_MSTR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ACCT_MSTR_EDW"'')) WHERE TABLE_NAME = ''MAP_ACCT_MSTR_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ACCUMULATION_SEQUENCE"'')) WHERE TABLE_NAME = ''MAP_ACCUMULATION_SEQUENCE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ALLOC_BAL_LEVEL"'')) WHERE TABLE_NAME = ''MAP_ALLOC_BAL_LEVEL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ALLOC_MTHD"'')) WHERE TABLE_NAME = ''MAP_ALLOC_MTHD'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ALLOC_SESS_STS"'')) WHERE TABLE_NAME = ''MAP_ALLOC_SESS_STS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ALLOC_SRC"'')) WHERE TABLE_NAME = ''MAP_ALLOC_SRC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ALLOC_STATUS"'')) WHERE TABLE_NAME = ''MAP_ALLOC_STATUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_AUTH_STATUS"'')) WHERE TABLE_NAME = ''MAP_AUTH_STATUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_CLAIM_MVMT_TYPE2"'')) WHERE TABLE_NAME = ''MAP_CLAIM_MVMT_TYPE2'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_CLAIM_USER"'')) WHERE TABLE_NAME = ''MAP_CLAIM_USER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_CLM"'')) WHERE TABLE_NAME = ''MAP_CLM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_CLM_EDW"'')) WHERE TABLE_NAME = ''MAP_CLM_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_CONTRACT_EDW"'')) WHERE TABLE_NAME = ''MAP_CONTRACT_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ENT_USR"'')) WHERE TABLE_NAME = ''MAP_ENT_USR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_FGU_AMOUNT"'')) WHERE TABLE_NAME = ''MAP_FGU_AMOUNT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_GGN_OUTSTANDING_PAYME"'')) WHERE TABLE_NAME = ''MAP_GGN_OUTSTANDING_PAYME'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_GROSS_RI"'')) WHERE TABLE_NAME = ''MAP_GROSS_RI'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_JOURNAL_TYPE"'')) WHERE TABLE_NAME = ''MAP_JOURNAL_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_LEDGER"'')) WHERE TABLE_NAME = ''MAP_LEDGER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_NARRATIVE"'')) WHERE TABLE_NAME = ''MAP_NARRATIVE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ORIG_BRKR"'')) WHERE TABLE_NAME = ''MAP_ORIG_BRKR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_ORIGINAL_CURRENCY"'')) WHERE TABLE_NAME = ''MAP_ORIGINAL_CURRENCY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_OS_STATUS"'')) WHERE TABLE_NAME = ''MAP_OS_STATUS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_OUTSTANDING_PAYMENT"'')) WHERE TABLE_NAME = ''MAP_OUTSTANDING_PAYMENT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PAID_AMT"'')) WHERE TABLE_NAME = ''MAP_PAID_AMT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PARTICIPANT"'')) WHERE TABLE_NAME = ''MAP_PARTICIPANT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PARTICIPANT_GROUPS"'')) WHERE TABLE_NAME = ''MAP_PARTICIPANT_GROUPS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_DIRECT"'')) WHERE TABLE_NAME = ''MAP_POLICY_DIRECT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_SIF_OIF"'')) WHERE TABLE_NAME = ''MAP_POLICY_SIF_OIF'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery

SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PARTICIPANT_EDW"'')) WHERE TABLE_NAME = ''MAP_PARTICIPANT_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PAYEE"'')) WHERE TABLE_NAME = ''MAP_PAYEE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PAYEE_EDW"'')) WHERE TABLE_NAME = ''MAP_PAYEE_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY"'')) WHERE TABLE_NAME = ''MAP_POLICY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_ASSUREDCONTACTS"'')) WHERE TABLE_NAME = ''MAP_POLICY_ASSUREDCONTACTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_DIRECT"'')) WHERE TABLE_NAME = ''MAP_POLICY_DIRECT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery

SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_QUOTE"'')) WHERE TABLE_NAME = ''MAP_POLICY_QUOTE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_POLICY_RI"'')) WHERE TABLE_NAME = ''MAP_POLICY_RI'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_PREMIUM_FLAG"'')) WHERE TABLE_NAME = ''MAP_PREMIUM_FLAG'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_REVENUE_CODE"'')) WHERE TABLE_NAME = ''MAP_REVENUE_CODE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_RI_ATTACHMENT_SEQ"'')) WHERE TABLE_NAME = ''MAP_RI_ATTACHMENT_SEQ'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_SETT_COMP"'')) WHERE TABLE_NAME = ''MAP_SETT_COMP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TIME"'')) WHERE TABLE_NAME = ''MAP_TIME'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TIRS_ACCT_DOC_TYP"'')) WHERE TABLE_NAME = ''MAP_TIRS_ACCT_DOC_TYP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TIRS_ACCT_USR"'')) WHERE TABLE_NAME = ''MAP_TIRS_ACCT_USR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TIRS_CLM"'')) WHERE TABLE_NAME = ''MAP_TIRS_CLM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TIRS_ORIG_CURR"'')) WHERE TABLE_NAME = ''MAP_TIRS_ORIG_CURR'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_ASLOB"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_ASLOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_ASSURED"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_ASSURED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_BROKER"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_BROKER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_BROKER_EDW"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_BROKER_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_INSURER"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_INSURER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_LOB"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_ORIGIN"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_ORIGIN'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_TYPE"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_TYPE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRANSACTION_TYPE_EDW"'')) WHERE TABLE_NAME = ''MAP_TRANSACTION_TYPE_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."MAP_TRX_BRCH"'')) WHERE TABLE_NAME = ''MAP_TRX_BRCH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."NAIC_2007"'')) WHERE TABLE_NAME = ''NAIC_2007'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."openbox_roe_exceptions"'')) WHERE TABLE_NAME = ''openbox_roe_exceptions'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."Reports"'')) WHERE TABLE_NAME = ''Reports'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_ACCOUNT"'')) WHERE TABLE_NAME = ''RS_DIRECT_ACCOUNT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_ACCOUNT_ALLOC"'')) WHERE TABLE_NAME = ''RS_DIRECT_ACCOUNT_ALLOC'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_CLAIM"'')) WHERE TABLE_NAME = ''RS_DIRECT_CLAIM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_RIATTACHMENTS"'')) WHERE TABLE_NAME = ''RS_DIRECT_RIATTACHMENTS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_UL"'')) WHERE TABLE_NAME = ''RS_DIRECT_UL'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_DIRECT_UNDERWRITING"'')) WHERE TABLE_NAME = ''RS_DIRECT_UNDERWRITING'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_RENEWAL_TO_QUOTE"'')) WHERE TABLE_NAME = ''RS_RENEWAL_TO_QUOTE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_RI_ACCT"'')) WHERE TABLE_NAME = ''RS_RI_ACCT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_RI_CASH"'')) WHERE TABLE_NAME = ''RS_RI_CASH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_RI_CLAIMS"'')) WHERE TABLE_NAME = ''RS_RI_CLAIMS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_RI_UNDERWRITING"'')) WHERE TABLE_NAME = ''RS_RI_UNDERWRITING'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_TIRS_CLAIMS"'')) WHERE TABLE_NAME = ''RS_TIRS_CLAIMS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."RS_WRITTEN_PREMIUM"'')) WHERE TABLE_NAME = ''RS_WRITTEN_PREMIUM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."sec_users"'')) WHERE TABLE_NAME = ''sec_users'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."solvency_II_regulatory_lookup"'')) WHERE TABLE_NAME = ''solvency_II_regulatory_lookup'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."StateCarrierTaxRate"'')) WHERE TABLE_NAME = ''StateCarrierTaxRate'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."StageDimension"'')) WHERE TABLE_NAME = ''StageDimension'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."StagePerformance"'')) WHERE TABLE_NAME = ''StagePerformance'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."SubLedger"'')) WHERE TABLE_NAME = ''SubLedger'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."tbl_ep_gp"'')) WHERE TABLE_NAME = ''tbl_ep_gp'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."tbl_ep_gp"'')) WHERE TABLE_NAME = ''tbl_ep_gp'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TBL_CLAIM_LLYDS"'')) WHERE TABLE_NAME = ''TBL_CLAIM_LLYDS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TBL_CLAIM_LLYDS_REPORT"'')) WHERE TABLE_NAME = ''TBL_CLAIM_LLYDS_REPORT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TBL_EP_GP_LLYDS"'')) WHERE TABLE_NAME = ''TBL_EP_GP_LLYDS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TBL_LLYDS_RISKSPLITS"'')) WHERE TABLE_NAME = ''TBL_LLYDS_RISKSPLITS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."tbl_lookup_lloyds_workflow"'')) WHERE TABLE_NAME = ''tbl_lookup_lloyds_workflow'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."TBL_PRICING_PMD"'')) WHERE TABLE_NAME = ''TBL_PRICING_PMD'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."trty_master"'')) WHERE TABLE_NAME = ''trty_master'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."V_ATT_CNTRCT_SEC_EDW"'')) WHERE TABLE_NAME = ''V_ATT_CNTRCT_SEC_EDW'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT.V_SWING_RATED_TREATY_SUMMARY'')) WHERE TABLE_NAME = ''V_SWING_RATED_TREATY_SUMMARY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery

SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_BRANCH"'')) WHERE TABLE_NAME = ''VW_BRANCH'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_CoverAllUsRiskAuto"'')) WHERE TABLE_NAME = ''vw_CoverAllUsRiskAuto'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_D_BINDER"'')) WHERE TABLE_NAME = ''VW_D_BINDER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_F_BINDER"'')) WHERE TABLE_NAME = ''VW_F_BINDER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_INSURER"'')) WHERE TABLE_NAME = ''VW_INSURER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_LOOKUP_DEFERRED_PROFIT_COMM"'')) WHERE TABLE_NAME = ''VW_LOOKUP_DEFERRED_PROFIT_COMM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--this view is performing poorly
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_MAP_POLICY_CLAIM"'')) WHERE TABLE_NAME = ''vw_MAP_POLICY_CLAIM'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_BROKER_CONTACT_GROUP"'')) WHERE TABLE_NAME = ''VW_MDM_BROKER_CONTACT_GROUP'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_COVERHOLDER"'')) WHERE TABLE_NAME = ''VW_MDM_COVERHOLDER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_CREDIT_CONTROL_WRITE_OFFS"'')) WHERE TABLE_NAME = ''VW_MDM_CREDIT_CONTROL_WRITE_OFFS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_EXECUTIVE_IN_CHARGE"'')) WHERE TABLE_NAME = ''VW_MDM_EXECUTIVE_IN_CHARGE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_SOURCE_TO_ISO_COUNTRY"'')) WHERE TABLE_NAME = ''VW_MDM_SOURCE_TO_ISO_COUNTRY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_UNDERWRITER"'')) WHERE TABLE_NAME = ''VW_MDM_UNDERWRITER'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_MDM_UNDERWRITER_AUTHORITY"'')) WHERE TABLE_NAME = ''VW_MDM_UNDERWRITER_AUTHORITY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_PARTICIPANT"'')) WHERE TABLE_NAME = ''VW_PARTICIPANT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_PARTICIPATION"'')) WHERE TABLE_NAME = ''VW_PARTICIPATION'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_POLICY_SOURCE"'')) WHERE TABLE_NAME = ''VW_POLICY_SOURCE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_producer"'')) WHERE TABLE_NAME = ''vw_producer'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_PRODUCT_DEPT_LOB"'')) WHERE TABLE_NAME = ''VW_PRODUCT_DEPT_LOB'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."VW_RS_DIRECT_ACCOUNT"'')) WHERE TABLE_NAME = ''VW_RS_DIRECT_ACCOUNT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskAuto"'')) WHERE TABLE_NAME = ''vw_UsRiskAuto'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskCrime"'')) WHERE TABLE_NAME = ''vw_UsRiskCrime'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskDirectorsAndOfficers"'')) WHERE TABLE_NAME = ''vw_UsRiskDirectorsAndOfficers'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskEmployeeBenefitsLiability"'')) WHERE TABLE_NAME = ''vw_UsRiskEmployeeBenefitsLiability'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskEmploymentPracticesLiability"'')) WHERE TABLE_NAME = ''vw_UsRiskEmploymentPracticesLiability'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskErrorsAndOmissions"'')) WHERE TABLE_NAME = ''vw_UsRiskErrorsAndOmissions'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskFiduciary"'')) WHERE TABLE_NAME = ''vw_UsRiskFiduciary'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskGeneralLiability"'')) WHERE TABLE_NAME = ''vw_UsRiskGeneralLiability'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskPolice"'')) WHERE TABLE_NAME = ''vw_UsRiskPolice'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."vw_UsRiskPublicOfficial"'')) WHERE TABLE_NAME = ''vw_UsRiskPublicOfficial'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY"'')) WHERE TABLE_NAME = ''WH_ST_MVR_REINS_CEDED_CLAIMS_SUMMARY'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."xrf_claim_type_cds"'')) WHERE TABLE_NAME = ''xrf_claim_type_cds'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."xrf_curr_cds"'')) WHERE TABLE_NAME = ''xrf_curr_cds'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."xrf_rpt_ofc"'')) WHERE TABLE_NAME = ''xrf_rpt_ofc'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
/*
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_Ceded_History_EDW_Dragon_Format"'')) WHERE TABLE_NAME = ''IBNR_Ceded_History_EDW_Dragon_Format'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_ALAE_Balance"'')) WHERE TABLE_NAME = ''IBNR_History_ALAE_Balance'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Balance"'')) WHERE TABLE_NAME = ''IBNR_History_Balance'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Ceded_Changes"'')) WHERE TABLE_NAME = ''IBNR_History_Ceded_Changes'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Changes_US_CAT"'')) WHERE TABLE_NAME = ''IBNR_History_Changes_US_CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Direct_Changes"'')) WHERE TABLE_NAME = ''IBNR_History_Direct_Changes'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Direct_Detail"'')) WHERE TABLE_NAME = ''IBNR_History_Direct_Detail'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Direct_Detail_COGNOS"'')) WHERE TABLE_NAME = ''IBNR_History_Direct_Detail_COGNOS'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Direct_Detail_Key"'')) WHERE TABLE_NAME = ''IBNR_History_Direct_Detail_Key'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
--SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Direct_Detail_Key"'')) WHERE TABLE_NAME = ''IBNR_History_Direct_Detail_Key'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Gross_Changes"'')) WHERE TABLE_NAME = ''IBNR_History_Gross_Changes'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_INT_CAT"'')) WHERE TABLE_NAME = ''IBNR_History_INT_CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_INT_CAT_Changes"'')) WHERE TABLE_NAME = ''IBNR_History_INT_CAT_Changes'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_RI_Changes"'')) WHERE TABLE_NAME = ''IBNR_History_RI_Changes'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_RI_Detail"'')) WHERE TABLE_NAME = ''IBNR_History_RI_Detail'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_SwingRated"'')) WHERE TABLE_NAME = ''IBNR_HISTORY_SWINGRATED'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_US_CAT"'')) WHERE TABLE_NAME = ''IBNR_History_US_CAT'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Worktable_Ceded"'')) WHERE TABLE_NAME = ''IBNR_History_Worktable_Ceded'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Worktable_Ceded_Dragon"'')) WHERE TABLE_NAME = ''IBNR_History_Worktable_Ceded_Dragon'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_History_Worktable_Gross"'')) WHERE TABLE_NAME = ''IBNR_History_Worktable_Gross'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_Monthly_Final_ULAE"'')) WHERE TABLE_NAME = ''IBNR_Monthly_Final_ULAE'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_Monthly_Final_ULAE_RI"'')) WHERE TABLE_NAME = ''IBNR_Monthly_Final_ULAE_RI'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_WorkTable_Monthly_Final"'')) WHERE TABLE_NAME = ''IBNR_WorkTable_Monthly_Final'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
SET @UpdateQuery = 'UPDATE netezza.edw_to_nz_table_rowcounts SET NZ_ROW_COUNT = (' + @LinkedServerQuery + '.RPT."IBNR_WorkTable_Monthly_Final_RI"'')) WHERE TABLE_NAME = ''IBNR_WorkTable_Monthly_Final_RI'' AND EDW_BUILD_DATE = ''' + @EDW_BUILD_DATE + ''''; EXEC sp_executesql @UpdateQuery
*/

        -- gather some basic NZ audit values
        --SELECT * FROM netezza.edw_nz_audit_results

				--DECLARE @EDW_BUILD_DATE VARCHAR(50)
				
				--This is the data date of the most recently completed buiild
				SELECT @EDW_BUILD_DATE = etlData FROM edw_staging.dbo.[_ETLControl] WHERE etlKey = 'Build_Date'

        ----------------------------------------------
        --- NZ Genius Premium
        ----------------------------------------------
        DECLARE @NZ_Premium DECIMAL(19,4) ,
               @NZ_CededPremium DECIMAL(19,4) ,
               @NZ_Brokerage DECIMAL(19,4) ,
               @NZ_CededBrokerage DECIMAL(19,4) ,
               @NZ_Commission DECIMAL(19,4) ,
               @NZ_CededCommission DECIMAL(19,4)
               
        SET @LinkedServerQuery = 'SELECT @NZ_Premium = NZ_Premium,
               @NZ_CededPremium = NZ_CededPremium,
               @NZ_Brokerage = NZ_Brokerage,
               @NZ_CededBrokerage = NZ_CededBrokerage,
               @NZ_Commission = NZ_Commission,
               @NZ_CededCommission = NZ_CededCommission FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT   NVL(SUM(PREMIUMUSD), 0) "NZ_Premium" ,
                       NVL(SUM(CEDEDPREMIUMUSD), 0) "NZ_CededPremium"  ,
                        NVL(SUM(BROKERAGEUSD), 0) "NZ_Brokerage" ,
                        NVL(SUM(CEDED_BROKERAGE_USD), 0)"NZ_CededBrokerage" ,
                       NVL(SUM(COMMISSIONUSD), 0)"NZ_Commission"   ,
                       NVL(SUM(CEDING_COMMISSION_USD), 0) "NZ_CededCommission" FROM ' + @NZDatabaseName
                       + '.RPT.RS_DIRECT_UNDERWRITING RS
                       INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_POLICY_DIRECT MP ON RS.DIRECT_MSTR_PLCY_OID = MP.BE_ID
               WHERE   SUBSTR(DIRECT_MSTR_PLCY_OID, 1, 1) NOT IN ( ''''D'''', ''''L'''' ,''''P'''')
                       AND RS.DIRECT_MSTR_PLCY_OID IS NOT NULL'')'
        
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_Premium DECIMAL(19,4) OUTPUT, 				
				       @NZ_CededPremium DECIMAL(19,4) OUTPUT,
               @NZ_Brokerage DECIMAL(19,4) OUTPUT,
               @NZ_CededBrokerage DECIMAL(19,4) OUTPUT,
               @NZ_Commission DECIMAL(19,4) OUTPUT,
               @NZ_CededCommission DECIMAL(19,4) OUTPUT', @NZ_Premium = @NZ_Premium OUTPUT
               , @NZ_CededPremium = @NZ_CededPremium OUTPUT
               , @NZ_Brokerage = @NZ_Brokerage OUTPUT
               , @NZ_CededBrokerage = @NZ_CededBrokerage OUTPUT
               , @NZ_Commission = @NZ_Commission OUTPUT
               , @NZ_CededCommission = @NZ_CededCommission OUTPUT
               
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_Premium WHERE SourceSystem = 'Genius' AND Category = 'Premium' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_CededPremium WHERE SourceSystem = 'Genius' AND Category = 'CededPremium' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_Brokerage WHERE SourceSystem = 'Genius' AND Category = 'Brokerage' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_CededBrokerage WHERE SourceSystem = 'Genius' AND Category = 'CededBrokerage' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_Commission WHERE SourceSystem = 'Genius' AND Category = 'Commission' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_CededCommission WHERE SourceSystem = 'Genius' AND Category = 'CededCommission' AND EDW_BUILD_DATE = @EDW_BUILD_DATE

        ----------------------------------------------
        --- NZ Genius Claims
        ----------------------------------------------

        DECLARE @NZ_GrossLossALAEPaid DECIMAL(19,4) ,
                @NZ_CededLossALAEPaid DECIMAL(19,4) ,
                @NZ_GrossLossALAEReserves DECIMAL(19,4) ,
                @NZ_CededLossALAEReserves DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @NZ_GrossLossALAEPaid = NZ_GrossLossALAEPaid,
               @NZ_CededLossALAEPaid = NZ_CededLossALAEPaid,
               @NZ_GrossLossALAEReserves = NZ_GrossLossALAEReserves,
               @NZ_CededLossALAEReserves = NZ_CededLossALAEReserves FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(clm.CLM_PD_USD), 0) AS NZ_GrossLossALAEPaid,
			        NVL(SUM(clm.CLM_PD_RI_USD), 0) AS NZ_CededLossALAEPaid,
			        NVL(SUM(clm.CLM_RES_USD), 0) AS NZ_GrossLossALAEReserves,
			        NVL(SUM(clm.CLM_RES_RI_USD), 0) AS NZ_CededLossALAEReserves
		        FROM ' + @NZDatabaseName + '.RPT.RS_DIRECT_CLAIM clm
		        INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_CLM_EDW map
		        ON clm.CLM_SECT_OID=map.BE_ID
		        where SUBSTR(DIRECT_MSTR_PLCY_OID,1,1) not in (''''D'''',''''L'''')
		        AND "CLM_TXN_HDR"  NOT LIKE   ''''WO-PROCEDE%'''''')'

        --SELECT @LinkedServerQuery
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_GrossLossALAEPaid DECIMAL(19,4) OUTPUT, 				
				       @NZ_CededLossALAEPaid DECIMAL(19,4) OUTPUT,
               @NZ_GrossLossALAEReserves DECIMAL(19,4) OUTPUT,
               @NZ_CededLossALAEReserves DECIMAL(19,4) OUTPUT'
               , @NZ_GrossLossALAEPaid = @NZ_GrossLossALAEPaid OUTPUT
               , @NZ_CededLossALAEPaid = @NZ_CededLossALAEPaid OUTPUT
               , @NZ_GrossLossALAEReserves = @NZ_GrossLossALAEReserves OUTPUT
               , @NZ_CededLossALAEReserves = @NZ_CededLossALAEReserves OUTPUT
                    
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_GrossLossALAEPaid WHERE SourceSystem = 'Genius' AND Category = 'GrossLossALAEPaid' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_CededLossALAEPaid WHERE SourceSystem = 'Genius' AND Category = 'CededLossALAEPaid' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_GrossLossALAEReserves WHERE SourceSystem = 'Genius' AND Category = 'GrossLossALAEReserves' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_CededLossALAEReserves WHERE SourceSystem = 'Genius' AND Category = 'CededLossALAEReserves' AND EDW_BUILD_DATE = @EDW_BUILD_DATE                

        ----------------------------------------------
        --- NZ Dragon Premium
        ----------------------------------------------

        DECLARE @NZ_DarwinPremium DECIMAL(19,4)
       
        SET @LinkedServerQuery = 'SELECT @NZ_DarwinPremium = NZ_DarwinPremium FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(PREMIUMUSD),0) AS NZ_DarwinPremium
		        FROM ' + @NZDatabaseName + '.RPT.RS_DIRECT_UNDERWRITING RS
            INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_POLICY_DIRECT MP ON RS.DIRECT_MSTR_PLCY_OID = MP.BE_ID
		        WHERE DIRECT_MSTR_PLCY_OID like ''''D%'''''')'
        
        --SELECT @LinkedServerQuery
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_DarwinPremium DECIMAL(19,4) OUTPUT'
               , @NZ_DarwinPremium = @NZ_DarwinPremium OUTPUT
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_DarwinPremium WHERE SourceSystem = 'Dragon' AND Category = 'Premium' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        ----------------------------------------------
        --- NZ Dragon Gross Loss
        ----------------------------------------------

        DECLARE @NZ_DRW_GrossLoss DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @NZ_DRW_GrossLoss = NZ_DRW_GrossLoss FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(CLM_PD_USD), 0) AS NZ_DRW_GrossLoss
            from ' + @NZDatabaseName + '.RPT.RS_DIRECT_CLAIM RS
		        INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_CLM_EDW CLM ON RS.CLM_SECT_OID=CLM.BE_ID
		        INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_POLICY_DIRECT POL ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
		        WHERE CLM_SECT_OID like ''''D%'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_DRW_GrossLoss DECIMAL(19,4) OUTPUT'
               , @NZ_DRW_GrossLoss = @NZ_DRW_GrossLoss OUTPUT

        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_DRW_GrossLoss WHERE SourceSystem = 'Dragon' AND Category = 'GrossLoss' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        ----------------------------------------------
        --- NZ Dragon Gross Loss Reserve
        ----------------------------------------------
        DECLARE @NZ_DRW_GrossLossReserve DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @NZ_DRW_GrossLossReserve = NZ_DRW_GrossLossReserve FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(CLM_RES_USD), 0) AS NZ_DRW_GrossLossReserve
        from EDW_PROD_LOAD.RPT.RS_DIRECT_CLAIM RS
        INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_CLM_EDW CLM ON RS.CLM_SECT_OID=CLM.BE_ID
        INNER JOIN ' + @NZDatabaseName + '.RPT.MAP_POLICY_DIRECT POL ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
        WHERE CLM_SECT_OID like ''''D%'''' and CLM_TXN_HDR like ''''DCR%'''' and CLM_TXN_HDR NOT like ''''DCRA%'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_DRW_GrossLossReserve DECIMAL(19,4) OUTPUT'
               , @NZ_DRW_GrossLossReserve = @NZ_DRW_GrossLossReserve OUTPUT

        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_DRW_GrossLossReserve WHERE SourceSystem = 'Dragon' AND Category = 'GrossLossReserve' AND EDW_BUILD_DATE = @EDW_BUILD_DATE

        ----------------------------------------------
        --- NZ TIRS Premium
        ----------------------------------------------

        DECLARE @NZ_tirsPremium DECIMAL(19,4) ,
                @NZ_tirscommission DECIMAL(19,4) ,
                @NZ_tirsbrokerage DECIMAL(19,4)
          		
        SET @LinkedServerQuery = 'SELECT @NZ_tirsPremium = NZ_tirsPremium
        , @NZ_tirscommission = NZ_tirscommission
        , @NZ_tirsbrokerage = NZ_tirsbrokerage
         FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(R.WRTN_PREM), 0) AS NZ_tirsPremium
            , NVL(SUM(R.COMM), 0) AS NZ_tirscommission
            , NVL(SUM(R.TIRS_ACCT_BRKRG), 0) AS NZ_tirsbrokerage
            FROM ' + @NZDatabaseName + '.RPT.RS_RI_ACCT R
            LEFT JOIN ' + @NZDatabaseName + '.RPT.MAP_CONTRACT_edw M  ON  R.CONTRACT_OID = M.BE_ID 
            WHERE M.CONTRACT_NBR NOT LIKE ''''P%''''
            AND M.CONTRACT_NBR NOT LIKE ''''AWAVS%''''
            AND M.TIRS_UW_ASSM_CEDED_CD != ''''C'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_tirsPremium DECIMAL(19,4) OUTPUT
        , @NZ_tirscommission DECIMAL(19,4) OUTPUT
        , @NZ_tirsbrokerage DECIMAL(19,4) OUTPUT'
        , @NZ_tirsPremium = @NZ_tirsPremium OUTPUT
        , @NZ_tirscommission = @NZ_tirscommission OUTPUT
        , @NZ_tirsbrokerage = @NZ_tirsbrokerage OUTPUT

        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_tirsPremium WHERE SourceSystem = 'TIRS' AND Category = 'Premium' AND EDW_BUILD_DATE = @EDW_BUILD_DATE        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_tirscommission WHERE SourceSystem = 'TIRS' AND Category = 'Commission' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_tirsbrokerage WHERE SourceSystem = 'TIRS' AND Category = 'Brokerage' AND EDW_BUILD_DATE = @EDW_BUILD_DATE

        ----------------------------------------------
        --- NZ Openbox Premium
        ----------------------------------------------

        DECLARE @NZ_OB_Premium DECIMAL(19,4)
        DECLARE @NZ_OB_Commision DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @NZ_OB_Premium = NZ_OB_Premium
        , @NZ_OB_Commision = NZ_OB_Commision
         FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(rs.PREMIUM),0) AS NZ_OB_PREMIUM
         ,      NVL(SUM(rs.COMMISION),0) AS NZ_OB_COMMISION
         FROM   ' + @NZDatabaseName + '.RPT.RS_DIRECT_UNDERWRITING rs
                JOIN ' + @NZDatabaseName + '.RPT.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
         WHERE  mpd.BE_ID LIKE ''''L%''''
                AND CEDED_MSTR_PLCY_OID = ''''9033237'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@NZ_OB_Premium DECIMAL(19,4) OUTPUT
        , @NZ_OB_Commision DECIMAL(19,4) OUTPUT'
        , @NZ_OB_Premium = @NZ_OB_Premium OUTPUT
        , @NZ_OB_Commision = @NZ_OB_Commision OUTPUT
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_OB_Premium WHERE SourceSystem = 'OpenBox' AND Category = 'Premium' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @NZ_OB_Commision WHERE SourceSystem = 'OpenBox' AND Category = 'Commission' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        
        ----------------------------------------------
        ---  NZ Openbox Claims
        ----------------------------------------------

        DECLARE @vnNZClaimReserveDirect DECIMAL(19,4)
        DECLARE @vnNZClaimPaymentDirect DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @vnNZClaimReserveDirect = vnNZClaimReserveDirect
        , @vnNZClaimPaymentDirect = vnNZClaimPaymentDirect
         FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT NVL(SUM(CLM_RES_ORIG), 0) AS vnNZClaimReserveDirect
        ,       NVL(SUM(CLM_PD_ORIG), 0) AS vnNZClaimPaymentDirect
        FROM    ' + @NZDatabaseName + '.RPT.RS_DIRECT_CLAIM
        WHERE   CLM_SECT_OID LIKE ''''L%'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@vnNZClaimReserveDirect DECIMAL(19,4) OUTPUT
        , @vnNZClaimPaymentDirect DECIMAL(19,4) OUTPUT'
        , @vnNZClaimReserveDirect = @vnNZClaimReserveDirect OUTPUT
        , @vnNZClaimPaymentDirect = @vnNZClaimPaymentDirect OUTPUT
        
        DECLARE @vnNZClaimReserveAssumed DECIMAL(19,4)
        DECLARE @vnNZClaimPaymentAssumed DECIMAL(19,4)

        SET @LinkedServerQuery = 'SELECT @vnNZClaimReserveAssumed = vnNZClaimReserveAssumed
        , @vnNZClaimPaymentAssumed = vnNZClaimPaymentAssumed
         FROM OPENQUERY(' + @LinkedServerName + ', ' + 
        '''SELECT  NVL(SUM(CHNG_R_1 + CHNG_AC_R_1 + CHNG_RES_F_1), 0) AS vnNZClaimReserveAssumed
        ,       NVL(SUM(IDMNT_A_1), 0) AS vnNZClaimPaymentAssumed
        FROM    ' + @NZDatabaseName + '.RPT.RS_RI_CLAIMS
        WHERE   CLM_CD LIKE ''''L%'''''')'
        
        EXEC sp_executesql @LinkedServerQuery, N'@vnNZClaimReserveAssumed DECIMAL(19,4) OUTPUT
        , @vnNZClaimPaymentAssumed DECIMAL(19,4) OUTPUT'
        , @vnNZClaimReserveAssumed = @vnNZClaimReserveAssumed OUTPUT
        , @vnNZClaimPaymentAssumed = @vnNZClaimPaymentAssumed OUTPUT
        
        
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @vnNZClaimReserveDirect WHERE SourceSystem = 'OpenBox' AND Category = 'Claim Reserve Direct' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @vnNZClaimPaymentDirect WHERE SourceSystem = 'OpenBox' AND Category = 'Claim Payment Direct' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @vnNZClaimReserveAssumed WHERE SourceSystem = 'OpenBox' AND Category = 'Claim Reserve Assumed' AND EDW_BUILD_DATE = @EDW_BUILD_DATE
        UPDATE netezza.edw_nz_audit_results SET NZ_Value = @vnNZClaimPaymentAssumed WHERE SourceSystem = 'OpenBox' AND Category = 'Claim Payment Assumed' AND EDW_BUILD_DATE = @EDW_BUILD_DATE

-- After collecting all the row counts and audit values, we now want to send out a report
-- showing the discrepancies
--

UPDATE netezza.edw_to_nz_table_rowcounts 
SET Diff = EDW_ROW_COUNT - NZ_ROW_COUNT

UPDATE netezza.edw_nz_audit_results 
SET Diff = EDW_Value - NZ_Value

--What level of difference is acceptable?
DECLARE @TotalRowCountDifference BIGINT = 0

SELECT @TotalRowCountDifference = SUM(Diff)
FROM netezza.edw_to_nz_table_rowcounts 

DECLARE @TotalValueDifference BIGINT = 0

SELECT @TotalValueDifference = SUM(Diff)
FROM netezza.edw_nz_audit_results 


IF (@TotalRowCountDifference != 0)
  RAISERROR('Cannot proceed with Netezza database switching as the row count discrepancy after refresh is too great.', 16, 1)

IF (@TotalValueDifference != 0)
  RAISERROR('Cannot proceed with Netezza database switching as the value discrepancy after refresh is too great.', 16, 1)
  
--SELECT * FROM netezza.edw_to_nz_table_rowcounts 

--SELECT * FROM netezza.edw_nz_audit_results


        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_process_end_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;
       
    END TRY

    BEGIN CATCH

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
