
/*
Now create the view on the compound 
*/
/* this statement select the info without the record count */
/********************************************/
/*       V3. Transaction Batches            */
/********************************************/


CREATE VIEW dbo.V_API_TB_ALL AS
SELECT
	batch.default_name     batch_name,
	ifd.default_name       ifd_name,
      batch.oid              batch_id,
	CASE WHEN psn_pty.pty IS NULL
		THEN CASE 	WHEN batch.status = 402653184 THEN 'NOT RUN'
			  	WHEN batch.status = 402653185 THEN '$LOADED'
			  	WHEN batch.status = 402653186 THEN '$IN_HOLD'
			  	WHEN batch.status = 402653188 THEN 'FAILED'
			  	WHEN batch.status = 402653192 THEN '$CHK_OUT'
			  	WHEN batch.status = 402653200 THEN '$PROMOTED'
			  	WHEN batch.status = 402653216 THEN 'RUNNING'
		      ELSE 'UNKNOWN'
		      END
	ELSE
	     psn_pty.pty 
      END    status,	
	psn_pty.dt_on_or_after status_date,
	psn_pty.dt_before      status_end_date,
	ifd.oid                ifd_id,
	ifd.default_name_id    name_id,
	batch.dt_on_or_after   start_date,
	batch.dt_before	     end_date
FROM
	wos_all_history batch
	JOIN abos AS ifd_assoc
	ON   ifd_assoc.c_wo=batch.oid
	AND  ifd_assoc.ass_typ= '$CMP_BAT'
	JOIN wos_all AS ifd
  	ON   ifd.oid = ifd_assoc.p_wo
	LEFT OUTER JOIN
	 (SELECT att.object_id, att.subject obj, att.start_date dt_on_or_after, att.end_date dt_before,
		  att.pty pty
	  FROM  attributet att 
	  WHERE att.pty IN ('$LOADED','$IN_HOLD','$PROMOTED','$CHK_OUT')
	  AND   att.value_type = 'Y'
	  ) psn_pty
	ON  psn_pty.obj = batch.oid
WHERE
	 batch.obj_typ='$TRN_BAT'

