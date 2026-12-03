-- Database: AW_STG
-- Schema: coverall
-- Procedure: populate_cv_alir_records


CREATE PROCEDURE coverall.populate_cv_alir_records
AS
BEGIN

	SET NOCOUNT ON;

	DECLARE @max_import_id BIGINT
	DECLARE @record_count INT
	DECLARE @batch_id INT
	DECLARE @cvalirfile_id INT
	DECLARE @recordsToProcess INT


	SELECT @batch_id = MAX(batch_id) FROM AW_SRC.coverall.EV_MIS_QUOTE_POLICIES
	SELECT @cvalirfile_id = COALESCE(MAX(cvalirfile_id),0)+1 FROM AW_STG.coverall.CV_ALIR_RECORDS	

	SELECT @recordsToProcess = COUNT(*)
	FROM AW_SRC.coverall.EV_MIS_QUOTE_POLICIES
	WHERE ENTITY_TYPE = 'POLICY'
	AND LEFT(ENTITY_REFERENCE, 6) != 'POLICY'	
	AND CONVERT(NVARCHAR(8), INSERT_DATETIME, 112) = CONVERT(VARCHAR, GETDATE(), 112)
	AND CONVERT(VARCHAR, CASE DATE_MODIFIED
										WHEN NULL 
											THEN DATE_CREATED
										ELSE DATE_MODIFIED
										END, 112) = CONVERT(VARCHAR, GETDATE() - 1, 112)

	-- IF (NOT EXISTS(SELECT 1 FROM coverall.CV_ALIR_RECORDS WHERE batch_id = @batch_id))
	IF (@recordsToProcess > 0)
	BEGIN

		-- Insert the header record
		INSERT INTO coverall.CV_ALIR_RECORDS (batch_id, cvalirfile_id,record_order, entity_reference, vehicle_no, CV_ALIR)
		SELECT @batch_id
			, @cvalirfile_id
			, record_order
			, entity_reference
			, vehicle_no	
			, rec AS CV_ALIR
		FROM coverall.cv_alir_efhr

		-- Insert the content
		INSERT INTO coverall.CV_ALIR_RECORDS (batch_id, cvalirfile_id, record_order,entity_reference, vehicle_no, CV_ALIR)
		SELECT @batch_id
			, @cvalirfile_id
			, CV_ALIR.record_order
			, CV_ALIR.entity_reference
			, CV_ALIR.vehicle_no	
			, CV_ALIR.rec AS CV_ALIR
		FROM (
				SELECT * FROM [coverall].[cv_alir_polr] WHERE batch_id = @batch_id			
				UNION
				SELECT * FROM [coverall].[cv_alir_prop] WHERE batch_id = @batch_id
				UNION
				SELECT * FROM [coverall].[cv_alir_prp1] WHERE batch_id = @batch_id
				UNION
				SELECT * FROM [coverall].[cv_alir_subj] WHERE batch_id = @batch_id
			) AS CV_ALIR		
		WHERE rec IS NOT NULL
		ORDER BY CV_ALIR.entity_reference, CV_ALIR.vehicle_no, CV_ALIR.record_order
	
		SELECT @record_count = COUNT(*)
		FROM coverall.CV_ALIR_RECORDS
		WHERE record_order != 0
		AND batch_id = @batch_id
		AND cvalirfile_id = @cvalirfile_id
	
		-- Insert the footer record
		-- Record count does not include header and footer records
		INSERT INTO coverall.CV_ALIR_RECORDS (batch_id, cvalirfile_id, record_order, entity_reference, vehicle_no, CV_ALIR)
		SELECT @batch_id
			, @cvalirfile_id
			, record_order
			, entity_reference
			, vehicle_no	
			, REPLACE(rec, 'EFTR000000000', 'EFTR' + REPLICATE('0', 9 - LEN(CONVERT(NVARCHAR(9), @record_count))) + CONVERT(NVARCHAR(9), @record_count))
		FROM coverall.cv_alir_eftr

	END

END
