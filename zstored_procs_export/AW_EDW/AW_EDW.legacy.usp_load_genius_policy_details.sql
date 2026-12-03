-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_genius_policy_details


CREATE PROCEDURE legacy.usp_load_genius_policy_details
AS

/*
 *	Name:			legacy.usp_load_genius_policy_details
 *	Author:			Neil Reilly
 *	Date:			2011-05-07
 *	Description:
 *	Revision:		7/13/12 tap Update to fix policies not being 100% fully earned when expired
 *	         		8/29/12 tap Added CededPolicyName
 *	         		1/30/13 tap Performance tune
 *	         		2/25/13 tap Add ASSMD_DIRECT_NAME
 *	         		4/19/13 tap Add EXP_DATE_GEN_WARRANTIES
 *	         		6/19/13 tap Add fields for Allied Worldwide
 *	         		12/11/13 tap Added CededPolicyType
 *	         		7/29/14 tap Added YOA
 *	         		9/27/16 tap Update query to filter on POL.PolicySource in ('GENIUS','OPENBOX')
 *	         		11/10/16 tap Change to truncate and insert into
 *	         		11/16/2022	Vladimir Savchuk	master & ceeded policy be_id
 *
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF

    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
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
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = 'genius_policy_details_previous')
		BEGIN
			DROP TABLE AW_EDW.legacy.genius_policy_details_previous
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = 'genius_policy_details')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename 'aw_edw.legacy.genius_policy_details',  'genius_policy_details_previous'
		END

		SELECT DISTINCT [DIRECT_MSTR_PLCY_OID],[CEDED_MSTR_PLCY_OID]
		INTO #direct_ceded_linkage
		FROM  EDW_PREPROD.[WHSUSR].[RS_DIRECT_UNDERWRITING] rs
		WHERE [source_key]  in (1,2)
		OPTION ( MAXDOP 4 );

        SELECT
                POL.MSTR_PLCY_CD_2 COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicySectionDetailCode ,
                RI.MSTR_PLCY_CD_2 COLLATE SQL_Latin1_General_CP1_CI_AS AS RIPolicySectionDetailCode ,
                POL.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS as [Policy Number],
                POL.PLCY_TYPE_NAME as [Policy Type],
                POL.BRANCH_NAME as [Policy Branch],
                POL.INCEPT__1 as [Inception Date],
                POL.PLCY_STAT_NAME as [Policy Status],
                POL.EXP__1 as [Expiry Date],
                POL.PLCY_PROD_GRP_NAME as [Product Group Name],
                POL.PLCY_PROD_DEPT_NAME as [Product Department Name],
                POL.PLCY_PROD_DEPT_CD as [Product Department Code],
                POL.PLCY_PROD_SECT_NAME as [Section Name],
                POL.PLCY_PUC_NAME as PUC,
                POL.PLCY_PUC_CD as [PUC Code],
                POL.PLCY_COV_TYPE_CD as [Policy Coverage Type Code],
                POL.PLCY_COV_TYPE_NAME as [Policy Coverage Type],
                POL.BRKR_CD as [Broker Code],
                POL.BRKR_NAME as [Broker Name],
                POL.ASSRD_NAME as [Assured Name] ,
                POL.ASSRD_CTRY as [Assured Country],
                POL.ASSRD_REG as [Assured Region],
                POL.ASSRD_ST as [Assured State],
                CASE WHEN POL.ASSRD_D_AND_B LIKE '0000%' THEN 'Uncoded' ELSE POL.ASSRD_D_AND_B END AS [Assured DBNumber] ,
                POL.UW_NAME as [Underwriter Name],
                CASE WHEN POL.REASSRD_NAME = 'Uncoded' THEN '' ELSE POL.REASSRD_NAME END AS [Reassured Name] ,
                CASE WHEN POL.ASSR_RPII_FLG IS NULL THEN 'N' ELSE POL.ASSR_RPII_FLG END AS [Assured RPII Flag] ,
                CASE WHEN POL.BRKR_RPII_FLG IS NULL THEN 'N' ELSE POL.BRKR_RPII_FLG END AS [Broker RPII Flag] ,
                CASE WHEN POL.REASSURED_RPII_FLAG IS NULL THEN 'N'
                     WHEN POL.REASSURED_RPII_FLAG = 'Uncoded' THEN 'N'
                     ELSE POL.REASSURED_RPII_FLAG END AS [Reassured RPII Flag] ,
                CONVERT(DECIMAL(20, 2),SECT_DET.OCC_LIMIT * SECT_DET.OCC_EXCH_RT) AS [Occurrence Limit (USD)] ,
                CONVERT(DECIMAL(20, 2),SECT_DET.OCC_PART_OF * SECT_DET.OCC_EXCH_RT) AS [Occurrence Part Of (USD)] ,
                CONVERT(DECIMAL(20, 2),SECT_DET.OCC_ATTACH * SECT_DET.OCC_EXCH_RT) AS [Occurrence Attachment (USD)] ,
                POL.LOB_CD ,
                POL.LOB_NAME ,
                POL.BRKRGRP_NAME ,
                POL.BRKRGRP_CD,
                POL.Policy_Source COLLATE SQL_Latin1_General_CP1_CI_AS as PolicySource,
                ISNULL(ATT_PLCY.ACTUARIAL_LOB,'Uncoded') as ActuarialLOB,
                POL.ASSRD_NAIC as AssuredNAICCode,
                ATT_PLCY.POLICY_SUBPRODUCT as PolicySubProduct,
                ATT_PLCY.US_BUSINESS_TYPE ,
                RI.MSTR_PLCY_NAME as CededPolicyName ,
                POL.ASSMD_DIRECT_NAME ,
                ATT_PLCY.EXP_DATE_GEN_WARRANTIES ,
                ATT_PLCY.AwwFlag ,
                ATT_PLCY.MasterAffiliateFlag ,
                ATT_PLCY.MasterPolicyNumber ,
                APAE.AFFILIATE_BUSINESSTYPE,
                APAE.AFFILIATE_BUSINESSTYPE_NAME ,
                APAE.AFFILIATE_BRANCH ,
                APAE.AFFILIATE_BRANCH_CD ,
                APAE.AFFILIATE_BRANCH_NAME ,
                APAE.AFFILIATE_DEPT ,
                APAE.AFFILIATE_DEPT_CD ,
                APAE.AFFILIATE_DEPT_NAME ,
                APAE.AFFILIATE_BRCH_GROUP ,
                APAE.Affiliate_Branch_Group_CD ,
                APAE.AFFILIATE_BRANCH_GROUP_NAME ,
                APAE.AFFILIATE_PLCY_LOB ,
                APAE.AFFILIATE_PLCY_LOB_CD ,
                APAE.AFFILIATE_PLCY_LOB_NAME ,
                APAE.AFFILIATE_GL_T1CODE ,
                RI.plcy_type_name as CededPolicyType ,
                POL.UW__1 as YOA,
				RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID as direct_master_policy_be_id,
				RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID as ceded_master_policy_be_id

		INTO    AW_EDW.legacy.genius_policy_details
        FROM    #direct_ceded_linkage RS_Direct_Underwriting
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID = POL.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI ON RS_Direct_Underwriting.CEDED_MSTR_PLCY_OID = RI.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON POL.PLCY_SECT_DET = SECT_DET.BE_ID
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE ON POL.PLCY_NBR = APAE.PLCY_NBR
        OPTION  ( MAXDOP 8 );

		CREATE CLUSTERED INDEX [CL_tmp_EP_GP_Policy] ON [legacy].[genius_policy_details]
		(
			[PolicySectionDetailCode] ASC,
			[Policy Number] ASC,
			[RIPolicySectionDetailCode] ASC
		)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90) ON [Index]
		
		CREATE NONCLUSTERED INDEX [ix_be_id] ON [legacy].[genius_policy_details] ([direct_master_policy_be_id]) INCLUDE ([ceded_master_policy_be_id])

			/*Gather info for etl_controller*/

        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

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

