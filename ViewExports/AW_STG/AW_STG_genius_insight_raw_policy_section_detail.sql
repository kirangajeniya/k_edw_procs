
CREATE VIEW [genius_insight].[raw_policy_section_detail]
AS
    /**********************************************************************************
	**		Name:	[genius_insight].raw_policy_section_detail
	**		Desc:	Used as the source for the lloyds policy etl.
	**
	**		Date:			Author:			Description:
	**		-----------		-----------		--------------------------------------
	**		05 Sep 2012		Simon Assender	A view to present the Genius policy section 
	**										details data as it appears in the source tables.
	**		
	**********************************************************************************/
	
--DEDUCTIONS ARE MULTIPLYING DUE TO ZUCE HAVING MORE VERSIONS THAT ZUCO	

WITH    zume_max
          AS ( SELECT   zume.MEMANU ,
                        zume.MEMASE ,
                        MAX(zume.MEEDNO) AS max_end
               FROM     aw_src.[genius_insight].ZUMEDF00_MasterEndorsement zume
               WHERE    zume.MEMAI1 = '1'
               GROUP BY zume.MEMANU ,
                        zume.MEMASE
             ),
        zuen_max
          AS ( SELECT   zuen.ENMANU ,
                        zuen.ENMASE ,
                        zuen.ENRKRS ,
                        zuen.ENSDSQ ,
                        MAX(zuen.ENEDNO) AS max_end
               FROM     AW_SRC.[genius_insight].ZUENDF00_SectionDetEndorsement zuen
               GROUP BY zuen.ENMANU ,
                        zuen.ENMASE ,
                        zuen.ENRKRS ,
                        zuen.ENSDSQ
             ),
        deductions
          AS ( SELECT   ZUDD.DDMANU ,
                        ZUDD.DDMASE ,
                        ZUDD.DDDGSQ ,
                        ZUDD.DDDGVS ,
                        SUM(ZUDD.DDDDAS) AS DDDDAS ,
                        SUM(DDDDPC) AS DDDDPC
               FROM     AW_SRC.[genius_insight].ZUDDDF00_Deduction ZUDD
               GROUP BY ZUDD.DDMANU ,
                        ZUDD.DDMASE ,
                        ZUDD.DDDGSQ ,
                        ZUDD.DDDGVS
             ),
        coverage_endorsement_premiums
          AS ( SELECT   CEMANU ,
                        CEMASE ,
                        COEDNO ,
                        CERKRS ,
                        CESDSQ ,
			--CECVSQ ,
                        SUM(CECVA1) AS CECVA1
               FROM     AW_SRC.[genius_insight].ZUCEDF00_CoverageEndorsement zuce
                        INNER JOIN --//getting the latest coverage as per ZUCO
                        AW_SRC.[genius_insight].ZUCODF00_Coverage zuco ON zuce.CEMANU = zuco.COMANU
                                                              AND zuce.CEMASE = zuco.COMASE
                                                              AND zuce.CERKRS = zuco.CORKRS
                                                              AND zuce.CESDSQ = zuco.COSDSQ
							--AND zuce.CECVSQ = zuco.COCVSQ
                                                              AND zuce.CEEDNO <= zuco.COEDNO

			--WHERE CEMANU = 611657
                                                              AND COCTCO = 'PREM'
               GROUP BY CEMANU ,
                        CEMASE ,
                        COEDNO ,
                        CERKRS ,
                        CESDSQ
             ),
        keyed_section_details
          AS ( SELECT 
		--TOP 100 
		--ZUME.MEPORF AS PolicyReference, -- testing only
                        CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10))
                        + CAST(ZUEN.ENRKRS AS VARCHAR(10))
                        + CAST(ISNULL(/*ZUCO.COCVSQ*/ZUEN.ENSDSQ, '') AS VARCHAR(10)) AS BIGINT) AS SectionDetailCode ,
		--ZUCO.COCTCO,
                        ZUSP.SPSPWL AS written_line_percentage ,
                        ZUSP.SPSPSL AS signed_line_percentage ,
                        ZUSP.SPSPWL AS actual_signed_line_percentage , --IN GENIUS THIS IS ONE OF THE SAME THING AS WRITTEN
                        ZUSP.SPPCOP AS broker_order_percentage ,
                        SUM(ISNULL(ZUDD.DDDDPC, 0))
                        + CASE WHEN SUM(ISNULL(ZUCE.CECVA1, 0)) = 0 THEN 0
                               ELSE ( SUM(ISNULL(ZUDD.DDDDAS, 0))
                                      / ( SUM(ISNULL(ZUCE.CECVA1, 0)) ) )
                                    * 100
                          END AS deduction_percentage ,
                        SUM(ISNULL(ZUDD.DDDDAS, 0))
                        + ( ( SUM(ISNULL(ZUDD.DDDDPC, 0)) / 100 )
                            * SUM(ISNULL(ZUCE.CECVA1, 0)) ) AS deduction_amount ,
                        ZUSP.SPSATS AS signed_order_percentage ,
                        ZUSP.SPSPES AS estimated_signed_line_percentage ,
                        SUM(ISNULL(ZUCE.CECVA1, 0) / ZUSP.SPSPSP) AS section_premium ,
                        ZUSP.SPSPSP AS share_percentage ,
                        ZUCO.COOGCU AS original_currency ,
                        SUM(ISNULL(ZUCE.CECVA1, 0)) AS section_premium_100 , -- this is stored in original currency. The accounting currency is USD.
                        SUM(ISNULL(ZUCE.CECVA1, 0)) * ZUCO.COEAEA AS section_premium_USD ,
                        ZUCO.COEAEA AS section_exchange_rate ,
                        ZUEN.ENA1CD AS region ,
                        ZUEN.ENA2CD AS country ,
                        ZUEN.ENA3CD AS state ,
                        ZUEN.ENC4CD AS geography_code ,
                        ZUEN.ENC1CD AS department ,
                        NULL AS iso_currency ,
                        ZUEN.ENC3CD AS PUC ,
                        ZUEN.ENC1CD AS product ,
                        ZUEN.ENC2CD AS line_of_business ,
                        CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10)) AS BIGINT) AS policy ,
                        CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10))
                        + CAST(ZUEN.ENRKRS AS VARCHAR(10)) AS BIGINT) AS policy_section ,
                        NULL AS policy_section_detail_reference ,
                        NULL AS policy_section_detail_name ,
                        ISNULL(ZUEN.ENEDNO, '000') + ISNULL(ZUCO.COEDNO, '000') AS endorsement_number
               FROM     --AW_SRC.[genius_insight].ZUCEDF00_CoverageEndorsement zuce
                        coverage_endorsement_premiums zuce
                        INNER JOIN --//getting the latest coverage as per ZUCO
                        AW_SRC.[genius_insight].ZUCODF00_Coverage zuco ON zuce.CEMANU = zuco.COMANU
                                                              AND zuce.CEMASE = zuco.COMASE
                                                              AND zuce.CERKRS = zuco.CORKRS
                                                              AND zuce.CESDSQ = zuco.COSDSQ
				--AND zuce.CECVSQ = zuco.COCVSQ
                                                              AND zuce.COEDNO = zuco.COEDNO		

	/*	INNER JOIN									--//only looking at coverages put in on a certain date
			AW_STG.temp.load_date load_date
				ON AW_STG.dbo.century_date_format_to_date(ZUCO.COCPST) = load_date.load_date
*/
                        LEFT JOIN AW_SRC.[genius_insight].ZUENDF00_SectionDetEndorsement zuen ON zuce.CEMANU = zuen.ENMANU
                                                              AND zuce.CEMASE = zuen.ENMASE
                                                              AND zuce.CESDSQ = zuen.ENSDSQ
                                                              AND zuce.CERKRS = zuen.ENRKRS
                        INNER JOIN --//getting the latest section details as per the max endorsement number
                        zuen_max ON zuen.ENMANU = zuen_max.ENMANU
                                    AND zuen.ENMASE = zuen_max.ENMASE
                                    AND zuen.ENSDSQ = zuen_max.ENSDSQ
                                    AND zuen.ENRKRS = zuen_max.ENRKRS
                                    AND zuen.ENEDNO = zuen_max.max_end
                        LEFT JOIN AW_SRC.[genius_insight].ZUMEDF00_MasterEndorsement zume ON zuce.CEMANU = zume.MEMANU
                                                              AND zuce.CEMASE = zume.MEMASE
                        INNER JOIN --//gettng the latest policy details as per the max endorsement number 
                        zume_max ON zume.MEMANU = zume_max.MEMANU
                                    AND zume.MEMASE = zume_max.MEMASE
                                    AND zume.MEEDNO = zume_max.max_end
                        INNER JOIN AW_SRC.[genius_insight].ZUSKDF00_Section ZUSK ON ZUSK.SKMANU = ZUCE.CEMANU
                                                              AND ZUSK.SKMASE = ZUCE.CEMASE
                                                              AND ZUSK.SKRKRS = ZUCE.CERKRS
                        LEFT JOIN AW_SRC.[genius_insight].ZUGSDF00_ParticipationGroup ZUGS --// consider joining this directly to ZUMA/ZUME
                        ON ZUSK.SKMANU = ZUGS.GSMANU
                           AND ZUSK.SKMASE = ZUGS.GSMASE	
										--
                        LEFT JOIN AW_SRC.[genius_insight].ZUGPDF00_ParticipationGroupVers ZUGP ON ZUGS.GSGSGN = ZUGP.GPGSGN	
										--
                        LEFT JOIN AW_SRC.[genius_insight].ZUSPDF00_Participation ZUSP ON ZUGP.GPGSGN = ZUSP.SPGSGN
                                                              AND ZUGP.GPGPMT = ZUSP.SPGPMT
                                                              AND ZUGP.GPGPSQ = ZUSP.SPGPSQ	
										--
                        LEFT JOIN AW_SRC.[genius_insight].ZUDGDF00_DeductionGroup ZUDG ON ZUCE.CEMANU = ZUDG.DGMANU
                                                              AND ZUCE.CEMASE = ZUDG.DGMASE
                                                              AND ZUCO.CODGSQ = ZUDG.DGDGSQ	
											--
                        LEFT JOIN AW_SRC.[genius_insight].ZUDVDF00_DeductionGroupVersion ZUDV ON ZUDG.DGMANU = ZUDV.DVMANU
                                                              AND ZUDG.DGMASE = ZUDV.DVMASE
                                                              AND ZUDG.DGDGSQ = ZUDV.DVDGSQ	
										--
                        LEFT JOIN --check if need to summarise deduction otherwise it multiplies the premiums?
			/*AW_SRC.[genius_insight].ZUDDDF00_Deduction ZUDD
				ON ZUDV.DVMANU = ZUDD.DDMANU
				AND ZUDV.DVMASE = ZUDD.DDMASE
				AND ZUDV.DVDGSQ = ZUDD.DDDGSQ
				AND ZUDV.DVDGVS = ZUDD.DDDGVS	*/ deductions ZUDD ON ZUDV.DVMANU = ZUDD.DDMANU
                                                              AND ZUDV.DVMASE = ZUDD.DDMASE
                                                              AND ZUDV.DVDGSQ = ZUDD.DDDGSQ
                                                              AND ZUDV.DVDGVS = ZUDD.DDDGVS
               WHERE    1 = 1
                        AND ZUME.MEMAI1 = '1' --only bringing back policies (not quotes etc)
                        AND ZUCO.COCTCO = 'PREM' --only bring back the premium related endorsements off of coverage.

		--AND zuco.COMANU = 576227
               GROUP BY CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10))
                        + CAST(ZUEN.ENRKRS AS VARCHAR(10))
                        + CAST(ISNULL(/*ZUCO.COCVSQ*/ZUEN.ENSDSQ, '') AS VARCHAR(10)) AS BIGINT) ,
			--ZUCO.COCTCO,
                        ZUSP.SPSPWL ,
                        ZUSP.SPSPSL ,
                        ZUSP.SPSPWL ,
                        ZUSP.SPPCOP ,
                        ZUSP.SPSATS ,
                        ZUSP.SPSPES ,
                        ZUCO.COEAEA ,
                        ZUCO.COOGCU ,
                        ZUSP.SPSPSP , -- not essential to be in the select
                        ZUEN.ENA1CD ,
                        ZUEN.ENA2CD ,
                        ZUEN.ENA3CD ,
                        ZUEN.ENC1CD ,
                        ZUEN.ENC2CD ,
                        ZUEN.ENC3CD ,
                        CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10)) AS BIGINT) ,
                        CAST(CAST(ZUEN.ENMANU AS VARCHAR(10))
                        + CAST(ZUEN.ENMASE AS VARCHAR(10))
                        + CAST(ZUEN.ENRKRS AS VARCHAR(10)) AS BIGINT) ,
                        ZUEN.ENC4CD ,
                        ISNULL(ZUEN.ENEDNO, '000') + ISNULL(zuco.COEDNO, '000') 
			--, ZUME.MEPORF -- for testing
                        
             )
    --SELECT * FROM keyed_section_details	

SELECT

--sd.policy, -- for testing only
--sd.policy_reference, -- for testing only
        sd.policy_section AS SectionCode ,
        sd.SectionDetailCode AS external_key ,
        sd.written_line_percentage ,
        sd.signed_line_percentage ,
        sd.actual_signed_line_percentage ,
        sd.broker_order_percentage ,
        sd.deduction_percentage ,
        sd.signed_order_percentage ,
        sd.estimated_signed_line_percentage ,
        sd.section_premium ,
        sd.section_premium_100 ,
        sd.section_premium_USD ,
        sd.section_exchange_rate ,
        sd.region ,
        sd.geography_code ,
        d.department_mapping_key ,			--sd.department,
        gcc.geo_country_key ,		--sd.country,
        cur.iso_currency_key ,		--sd.original_currency,
--sd.section_status			--needed here as well as at section level?
        p.PUC_mapping_key ,					--sd.PUC,
        prd.product_mapping_key ,			--sd.product,
        lob.line_of_business_mapping_key ,	--sd.line_of_business,
        pol.policy_key ,				--sd.policy,
        polsec.policy_section_key ,	--sd.policy_section,
        polsec.policy_section_reference ,
        polsec.policy_section_name ,
        polsec.policy_section_mapping_key ,
        sd.policy_section_detail_name ,
        sd.policy_section_detail_reference ,
        sd.endorsement_number
FROM    keyed_section_details sd
        CROSS JOIN INSIGHT..sources s
        LEFT JOIN INSIGHT.mapping.currencies cur ON sd.original_currency = cur.currency_code
                                                   AND cur.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.departments d ON sd.department = d.department_code
                                                  AND d.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.PUCs p ON sd.PUC = p.PUC_code
                                           AND p.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.products prd ON sd.product = prd.product_code
                                                 AND prd.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.line_of_business lob ON sd.line_of_business = lob.line_of_business_code
                                                         AND lob.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.policies pol ON sd.policy = pol.external_key
                                                 AND pol.source_key = s.source_key
        LEFT JOIN INSIGHT.mapping.policy_sections polsec ON sd.policy_section = polsec.external_key
                                                           AND pol.source_key = s.source_key
        LEFT JOIN AW_EDW..geo_country_codes gcc ON gcc.country_name = sd.country --**CHECK THIS**
WHERE   s.source_name = 'GENIUS'

