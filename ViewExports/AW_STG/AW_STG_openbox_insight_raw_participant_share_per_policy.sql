
CREATE  view openbox_insight.[raw_participant_share_per_policy] AS 
SELECT  pc.i1_c_obxprt , -- link from particpant to broker
        pc.r3_n_omr , -- external RI policy number
        pc.r3_n_2_broker_key , -- link from particpant to broker (investigate this one)
        pc.r3_r_uwref , 
        pc.r3_n_ord , 
        pc.r5_p_propn , -- participant share of cession
        pc.r5_p_placed_propn , -- participant share of whole
        pc.r5_c_leader_ind , -- is leader flag
        p.i1_c_prt_cd1 , -- participant code
        p.i1_t_pfxname , 
        p.i1_t_name_search AS p_i1_t_name_search  , -- participant name
        p.i1_c_prt_cd , 
        --b.i1_c_obxprt , -- broker number
        p2.i1_t_name_search AS b_i1_t_name_search -- broker name
FROM    AW_SRC.openbox_insight.r5_3_propn pc
        INNER JOIN AW_SRC.openbox_insight.i1_1_partner p ON pc.i1_c_obxprt = p.i1_c_obxprt
        LEFT  JOIN AW_SRC.openbox_insight.r3_2_broker b ON pc.r3_n_2_broker_key = b.r3_n_2_broker_key
        LEFT JOIN AW_SRC.openbox_insight.i1_1_partner p2 ON b.i1_c_obxprt = p2.i1_c_obxprt


