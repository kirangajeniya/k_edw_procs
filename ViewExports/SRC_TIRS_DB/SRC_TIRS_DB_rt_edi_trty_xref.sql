CREATE VIEW rt.edi_trty_xref
            AS SELECT 
			comp ,
			facl ,
			treaty ,
			uy ,
			trc_und_yr ,
			touch_id ,
			eff_date ,
			exp_date ,
			touch_dt ,
			cont_share ,
			ref_no ,
			treaty_name ,
			lirma_ref_no ,
			trty_or_fac_flg ,
			rpt_ofc_cd ,
			fac_type ,
			edi_ref_no  FROM AW_SRC.tirs.edi_trty_xref

