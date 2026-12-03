-- Database: AW_SRC
-- Schema: darwin
-- Procedure: usp_validate_extract


CREATE PROCEDURE [darwin].[usp_validate_extract]
AS 
    BEGIN
	
        SET NOCOUNT ON 

        DECLARE @source_rows INT ,
            @audit_rows INT ,
            @raise_error INT = 0 ,
			@darwin_extract_process_end_datetime datetime ,
			@darwin_extract_proc_already_run_flag bit = 0

        SELECT  @darwin_extract_process_end_datetime = process_end_datetime
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'SSIS.usp_DRW_Data_Extracts'

		IF @darwin_extract_process_end_datetime is not null and convert(date, @darwin_extract_process_end_datetime) < convert(date, getdate())
			BEGIN
				set @darwin_extract_proc_already_run_flag = 0
			END
		ELSE
			BEGIN
				set @darwin_extract_proc_already_run_flag = 1
			END

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_ACCOUNT'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_ACCOUNT

        IF ( @audit_rows != @source_rows ) and @darwin_extract_proc_already_run_flag = 0
            BEGIN
                ----PRINT 'ssis_load_V_EDW_ACCOUNT'
                SET @raise_error = @raise_error + 1
            END
								 
        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_PRODUCER'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_PRODUCER

        IF ( @audit_rows != @source_rows ) and @darwin_extract_proc_already_run_flag = 0
            BEGIN
                --PRINT 'ssis_load_V_EDW_PRODUCER'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT @audit_rows = rows_processed 
        FROM etl.dbo.etl_controller (NOLOCK) 
        WHERE process_name = 'ssis_load_V_EDW_PRODUCERCONTACT'

        SELECT @source_rows = COUNT(*) 
        FROM AW_SRC.darwin.V_EDW_PRODUCERCONTACT

        IF ( @audit_rows != @source_rows ) and @darwin_extract_proc_already_run_flag = 0
            BEGIN
                ----PRINT 'ssis_load_V_EDW_PRODUCERCONTACT'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_SUBMISSION'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_SUBMISSION

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_SUBMISSION'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_TRANSACTIONS'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_TRANSACTIONS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_TRANSACTIONS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   group_name = 'darwin_extract' and process_name = 'ssis_load_V_MASTER_AFFILIATE'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_MASTER_AFFILIATE

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_MASTER_AFFILIATE'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 
 
        SELECT @audit_rows = rows_processed 
        FROM etl.dbo.etl_controller (NOLOCK) 
        WHERE process_name = 'ssis_load_DRG_MVD_DW_CITY_STATE_ZIP_COUNTY'

        SELECT @source_rows = COUNT(*) 
        FROM AW_SRC.darwin.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY

        IF ( @audit_rows != @source_rows)
            BEGIN
                --PRINT 'ssis_load_DRG_MVD_DW_CITY_STATE_ZIP_COUNTY'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_MVD_POLICY_KB_MMLTC'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.MVD_POLICY_KB_MMLTC

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_MVD_POLICY_KB_MMLTC'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_EDW_DRAGON_IVOS_USERS'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.EDW_DRAGON_IVOS_USERS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_EDW_DRAGON_IVOS_USERS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_RI_TREATY'

        SELECT  @source_rows = COUNT(*)
        FROM    SRC_DRW_DB.dbo.V_EDW_RI_TREATY

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_RI_TREATY'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_RI_REINSURERS'

        SELECT  @source_rows = COUNT(*)
        FROM    SRC_DRW_DB.dbo.V_EDW_RI_REINSURERS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_RI_REINSURERS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_RI_BROKERS'

        SELECT  @source_rows = COUNT(*)
        FROM    SRC_DRW_DB.dbo.V_EDW_RI_BROKERS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_RI_BROKERS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_MVR_DW_REINSURERS_BY_TREATY'

        SELECT  @source_rows = COUNT(*)
        FROM    SRC_DRW_DB.dbo.MVR_DW_REINSURERS_BY_TREATY

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_MVR_DW_REINSURERS_BY_TREATY'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_EDW_RI_REINSURERS'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_RI_REINSURERS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_EDW_RI_REINSURERS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_EDW_CLAIM_MASTER'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_MASTER

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_EDW_CLAIM_MASTER'
                SET @raise_error = @raise_error + 1

            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_EDW_CLAIM_PAYEE'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.EDW_CLAIM_PAYEE

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_EDW_CLAIM_PAYEE'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_LITIGATION'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_LITIGATION

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_LITIGATION'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_GROSS_PAYMENTS'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_GROSS_PAYMENTS

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_GROSS_PAYMENTS'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_GROSS_RESERVES'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_GROSS_RESERVES

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_GROSS_RESERVES'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIMANT_MASTER'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIMANT_MASTER

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIMANT_MASTER'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_VEHICLE_MASTER'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_VEHICLE_MASTER

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'V_EDW_CLAIM_VEHICLE_MASTER'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_CONTACT'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_CONTACT

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_CONTACT'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_DIARY'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_DIARY

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_DIARY'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_LITIGATION_TYPES'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_LITIGATION_TYPES

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_LITIGATION_TYPES'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_SUBROGATION'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_SUBROGATION

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_SUBROGATION'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIM_LOG'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIM_LOG

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIM_LOG'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_CLAIMANT_LOG'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_CLAIMANT_LOG

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_CLAIMANT_LOG'
                SET @raise_error = @raise_error + 1
            END

        SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_V_EDW_AWAC_CLAIMANT_LOG'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.V_EDW_AWAC_CLAIMANT_LOG

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_V_EDW_AWAC_CLAIMANT_LOG'
                SET @raise_error = @raise_error + 1
            END

		SET @audit_rows = NULL 
        SET @source_rows = NULL 

        SELECT  @audit_rows = rows_processed
        FROM    etl.dbo.etl_controller (NOLOCK)
        WHERE   process_name = 'ssis_load_AW_BRANCH'

        SELECT  @source_rows = COUNT(*)
        FROM    AW_SRC.darwin.dragon_branch

        IF ( @audit_rows != @source_rows ) 
            BEGIN
                --PRINT 'ssis_load_AW_BRANCH'
                SET @raise_error = @raise_error + 1
            END

        SELECT  @raise_error

    END
