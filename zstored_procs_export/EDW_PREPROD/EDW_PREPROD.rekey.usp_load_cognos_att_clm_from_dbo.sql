-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_clm_from_dbo


CREATE PROCEDURE  rekey.usp_load_cognos_att_clm_from_dbo
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);

    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

			DECLARE @RowNumberSeed int
			SELECT @RowNumberSeed = MAX(be_id) FROM edw_preprod.cognos.att_clm

			--  rows
			   INSERT INTO cognos.att_clm
						(
							be_id,
							clm_cd,
							be_name,
							CLAIM_CLOSED_DATE,
							CLM_MSTR_REF,
							DT_LOSS_FROM,
							DT_LOSS_TO,
							EVNT_DT,
							ADVSD_DT,
							ATTCH_DT,
							LOSS_BRKR_REF1,
							LOSS_BRKR_REF2,
							DT_LAST_MVMT,
							DT_LAST_SEEN,
							NEXT_RVW_DT,
							DT_LAST_UPDT,
							ADVISE_TYPE_QUALIFIER,
							CLM_STAT,
							CLM_TYP,
							LOSS_AREA,
							DT_LOSS_QUAL,
							MSTR_PLCY_PAREN4,
							LOSS_CAUSE,
							ORIGIN_BRCH,
							SBRGTN,
							DNL_RSN,
							ACTN,
							INTGRTD_OCC,
							NRTV_GRP,
							CLM_HNDLR,
							LOSS_ANAL2,
							LOSS_ANAL3,
							LOSS_ANAL4,
							LVL1_CAT,
							LVL2_CAT,
							LVL3_CAT,
							HNDL_BRNCH,
							ULU,
							CLAIMANT,
							CA,
							LB,
							ECH,
							start_date,
							end_date,
							insert_batch_key,
							hash_value,
							old_be_id,
							source_key
						)

				SELECT  
					--ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,	
				(@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
				   [CLM_CD]
				  ,[BE_NAME]
				  ,[CLAIM_CLOSED_DATE]
				  ,[CLM_MSTR_REF]
				  ,[DT_LOSS_FROM]
				  ,[DT_LOSS_TO]
				  ,[EVNT_DT]
				  ,[ADVSD_DT]
				  ,[ATTCH_DT]
				  ,[LOSS_BRKR_REF1]
				  ,[LOSS_BRKR_REF2]
				  ,[DT_LAST_MVMT]
				  ,[DT_LAST_SEEN]
				  ,[NEXT_RVW_DT]
				  ,[DT_LAST_UPDT]
				  ,[ADVISE_TYPE_QUALIFIER]
				  ,[CLM_STAT]
				  ,[CLM_TYP]
				  ,[LOSS_AREA]
				  ,[DT_LOSS_QUAL]
				  ,[MSTR_PLCY_PAREN4]
				  ,[LOSS_CAUSE]
				  ,[ORIGIN_BRCH]
				  ,[SBRGTN]
				  ,[DNL_RSN]
				  ,[ACTN]
				  ,[INTGRTD_OCC]
				  ,[NRTV_GRP]
				  ,[CLM_HNDLR]
				  ,[LOSS_ANAL2]
				  ,[LOSS_ANAL3]
				  ,[LOSS_ANAL4]
				  ,[LVL1_CAT]
				  ,[LVL2_CAT]
				  ,[LVL3_CAT]
				  ,[HNDL_BRNCH]
				  ,[ULU]
				  ,[CLAIMANT]
				  ,[CA]
				  ,[LB]
				  ,[ECH]
                      
				  ,[start_date]
				  ,[end_date]
				  ,0 AS [insert_batch_key]
				  --,[modify_batch_key]
				  --,[update_mpd]
				  ,SUBSTRING(
							 master.dbo.fn_varbintohexstr(HASHBYTES(
																	   'SHA1',
																	   (be_name
																		+ CAST(ISNULL(CLAIM_CLOSED_DATE, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(CLM_MSTR_REF, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LOSS_FROM, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LOSS_TO, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(EVNT_DT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(ADVSD_DT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(ATTCH_DT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_BRKR_REF1, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_BRKR_REF2, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LAST_MVMT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LAST_SEEN, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(NEXT_RVW_DT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LAST_UPDT, '1900-01-01') AS VARCHAR(255))
																		+ CAST(ISNULL(ADVISE_TYPE_QUALIFIER, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(CLM_STAT, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(CLM_TYP, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_AREA, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(DT_LOSS_QUAL, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(MSTR_PLCY_PAREN4, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_CAUSE, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(ORIGIN_BRCH, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(SBRGTN, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(DNL_RSN, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(ACTN, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(INTGRTD_OCC, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(NRTV_GRP, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(CLM_HNDLR, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_ANAL2, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_ANAL3, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LOSS_ANAL4, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LVL1_CAT, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LVL2_CAT, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LVL3_CAT, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(HNDL_BRNCH, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(ULU, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(CLAIMANT, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(CA, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(LB, 0) AS VARCHAR(255))
																		+ CAST(ISNULL(ECH, 0) AS VARCHAR(255))
																	   )
																   )
														 ),
							 3,
							 32
						 ) AS hash_value                        
						,[old_be_id]
						,[source_key]
					FROM    ( 
						--207378
						SELECT    DISTINCT tt.be_id AS be_id,
									s.clm_cd AS row_key

					  ,s.[CLM_CD]
					  ,s.[BE_NAME]
					  ,s.[CLAIM_CLOSED_DATE]
					  ,s.[CLM_MSTR_REF]
					  ,s.[DT_LOSS_FROM]
					  ,s.[DT_LOSS_TO]
					  ,s.[EVNT_DT]
					  ,s.[ADVSD_DT]
					  ,s.[ATTCH_DT]
					  ,s.[LOSS_BRKR_REF1]
					  ,s.[LOSS_BRKR_REF2]
					  ,s.[DT_LAST_MVMT]
					  ,s.[DT_LAST_SEEN]
					  ,s.[NEXT_RVW_DT]
					  ,s.[DT_LAST_UPDT]
					  ,s.[ADVISE_TYPE_QUALIFIER]
					  ,CS.BE_ID as [CLM_STAT]
					  ,CT.BE_ID as [CLM_TYP]
					  ,LA.BE_ID as [LOSS_AREA]
					  ,LQ.BE_ID as [DT_LOSS_QUAL]
					  ,MP.BE_ID as [MSTR_PLCY_PAREN4]
					  ,LC.BE_ID as [LOSS_CAUSE]
					  ,OB.BE_ID as [ORIGIN_BRCH]
					  ,SG.BE_ID as [SBRGTN]
					  ,DR.BE_ID as [DNL_RSN]
					  ,AT.BE_ID as [ACTN]
					  ,IO.BE_ID as [INTGRTD_OCC]
					  ,NG.BE_ID as [NRTV_GRP]
					  ,CH.BE_ID as [CLM_HNDLR]
					  ,LA2.BE_ID as [LOSS_ANAL2]
					  ,LA3.BE_ID as [LOSS_ANAL3]
					  ,LA4.BE_ID as [LOSS_ANAL4]
					  ,LV1.BE_ID as [LVL1_CAT]
					  ,LV2.BE_ID as [LVL2_CAT]
					  ,LV3.BE_ID as [LVL3_CAT]
					  ,HB.BE_ID as [HNDL_BRNCH]
					  ,UL.BE_ID as [ULU]
					  ,CLMT.BE_ID as [CLAIMANT]
					  ,ca.BE_ID as [CA]
					  ,LB.BE_ID as [LB]
					  ,ECH.BE_ID as [ECH]
					  ,s.[start_date]
					  ,s.end_date
				  ,NULL AS insert_batch_key
				  ,NULL AS [hash_value]
				  --,'P'+ CAST( (@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY s.clm_cd )) AS VARCHAR(22))AS old_be_id
				  ,s.BE_ID AS old_be_id
				  ,2 AS source_key

			--SELECT TOP 10 *
			--SELECT COUNT(*)
			--SELECT *
			 FROM edw_preprod.dbo.ATT_CLM s
 				LEFT JOIN EDW_PREPROD.cognos.att_clm_stat cs ON S.clm_stat = cs.old_be_id AND cs.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_clm_typ ct ON S.CLM_TYP = ct.old_be_id AND ct.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_loss_area la ON S.LOSS_AREA = la.old_be_id AND la.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_dt_loss_qual lq ON S.DT_LOSS_QUAL = lq.old_be_id AND lq.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_mstr_plcy mp ON mp.old_be_id = S.MSTR_PLCY_PAREN4 COLLATE DATABASE_DEFAULT
				LEFT JOIN EDW_PREPROD.cognos.att_loss_cause lc ON lc.old_be_id = S.LOSS_CAUSE AND lc.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_origin_brch ob ON ob.old_be_id = S.ORIGIN_BRCH AND ob.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_sbrgtn sg ON sg.old_be_id = S.SBRGTN AND sg.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_dnl_rsn dr ON dr.old_be_id= S.[DNL_RSN] AND dr.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_actn at ON at.old_be_id = S.ACTN AND at.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_intgrtd_occ io ON io.old_be_id = S.INTGRTD_OCC AND io.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_nrtv_grp ng ON ng.old_be_id = S.NRTV_GRP AND ng.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_clm_hndlr ch ON ch.old_be_id = S.CLM_HNDLR AND ch.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_loss_anal2 la2 ON la2.old_be_id = S.LOSS_ANAL2 AND la2.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_loss_anal3 la3 ON la3.old_be_id = S.LOSS_ANAL3 AND la3.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_loss_anal4 la4 ON la4.old_be_id = S.LOSS_ANAL4 AND la4.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_lvl1_cat lv1 ON lv1.old_be_id = S.LVL1_CAT AND lv1.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_lvl2_cat lv2 ON lv2.old_be_id = S.LVL2_CAT AND lv2.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_lvl3_cat lv3 ON lv3.old_be_id = S.LVL3_CAT AND lv3.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_hndl_brnch hb ON hb.old_be_id = S.HNDL_BRNCH AND hb.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_ULU ul ON ul.old_be_id = S.ULU AND ul.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT CLMT ON CLMT.old_be_id = S.CLAIMANT AND CLMT.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_ca ca    ON  s.CA=ca.old_be_id COLLATE DATABASE_DEFAULT AND ca.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_lb lb    ON  s.LB=lb.old_be_id COLLATE DATABASE_DEFAULT AND lb.end_date = '9999-12-31'
				LEFT JOIN EDW_PREPROD.cognos.att_ech ech ON ech.old_be_id = S.ECH AND ech.end_date = '9999-12-31'
						  --FROM      AW_STG.kalido.ATT_PLCY_SECT s
									LEFT JOIN EDW_PREPROD.cognos.att_CLM tt ON s.clm_cd collate database_default = tt.clm_cd

																		  AND tt.end_date = '9999-12-31'
																		  AND tt.source_key = 2
															  
											WHERE 1 = 1
											AND s.END_DATE = '9999-12-31 00:00:00.000'
											AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_CLM WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
			AND ISNUMERIC(s.clm_cd) = 1
			--AND S.clm_cd='10046'
			--AND s.clm_cd = '100009'

						 ) source_data    
				/*Update etl_controller:*/

				--EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
				--	@pn_rows_processed = @v_rows_processed,
				--	@pdt_data_datetime = @v_data_datetime,
				--	@pdt_process_start_datetime = @v_process_start_datetime,
				--	@pdt_process_end_datetime = @v_process_end_datetime,
				--	@pn_error_number = @v_error,
				--	@ps_comment = NULL,
				--	@pn_max_processed_event_id = @v_max_event_id;


				COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading Rekey cognos.att_clm error msg: ' +ERROR_MESSAGE();

            /*Update etl_controller:*/

            --EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            --    @pn_rows_processed = @v_rows_processed,
            --    @pdt_process_start_datetime = @v_process_start_datetime,
            --    @pdt_data_datetime = @v_data_datetime,
            --    @pdt_process_end_datetime = @v_process_end_datetime,
            --    @pn_error_number = @v_error,
            --    @ps_comment = @v_user_message,
            --    @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;
