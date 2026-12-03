
-- Jan 2007 As for v_security but with a dummy row at the end
-- If v_security changes this one has to be modified too

-- Jun 07, UNION becomes UNION ALL for performance improvements when using security
-- If used in a JOIN then the implied DISTINCT fromm the UNION must be added
-- rejigged ordering too

	CREATE VIEW [v_securityMinOneRow] AS ( 
	SELECT 
		'$SYSADMIN' SEC_USER, 
		ACLS.OBJECT_ID SEC_RACL, 
		'$CACL_RD' SEC_RESTRICTION, 
		'$SYSADMG' SEC_GROUP 
	FROM 
		THINGT ACLS 
	WHERE 
		ACLS.THING1 = '$ACL' AND 
		ACLS.end_date > getdate() AND
		ACLS.start_date <= getdate()
	UNION ALL
	SELECT '$SYSADMIN','DUMMY','$CACL_RD','DUMMY'
	UNION ALL
	SELECT 
		RES1.THING3 SEC_USER, 
		RES1.THING2 SEC_RACL, 
		RES1.THING1 SEC_RESTRICTION, 
		NULL SEC_GROUP 
	FROM 
		THINGT RES3, 
		ABOS RES2, 
		THINGT RES1 
	WHERE 
		RES3.OBJECT_ID = RES1.THING2 AND 
		RES3.THING1 = '$ACL' AND 
		RES2.dt_before > getdate() AND
		RES2.dt_on_or_after <= getdate() AND
		RES2.C_WO = RES1.THING3 AND 
		RES2.ASS_TYP = '$CLSN_BE' AND 
		RES2.P_WO = '$CBE_USR' AND 
		RES1.end_date > getdate() AND
		RES1.start_date <= getdate()
	UNION ALL
	SELECT 
		RES1.C_WO SEC_USER, 
		RES2.P_WO SEC_RACL, 
		RES2.ASS_TYP SEC_RESTRICTION, 
		RES2.C_WO SEC_GROUP 
	FROM 
		THINGT RES3, 
		ABOS RES2, 
		ABOS RES1 
	WHERE 
		RES3.OBJECT_ID = RES2.P_WO AND 
		RES3.THING1 = '$ACL' AND 
		RES2.dt_before > getdate() AND
		RES2.dt_on_or_after <= getdate() AND
		RES2.C_WO = RES1.P_WO AND 
		RES1.ASS_TYP = '$__GRP_USR' AND 
		RES1.dt_before > getdate() AND
		RES1.dt_on_or_after <= getdate()
	)

