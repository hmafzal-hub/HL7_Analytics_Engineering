import streamlit as st
import pandas as pd
from sqlalchemy import create_engine

# -------------------------------
# Database Connection
# -------------------------------

engine = create_engine(
    "postgresql+psycopg2://user:****@localhost:5432/hl7_db"
)

st.set_page_config(layout="wide")
st.title("Healthcare Analytics Dashboard")

# -------------------------------
# Sidebar Navigation
# -------------------------------

page = st.sidebar.selectbox(
    "Select Page",
    ["Population Overview", "Cohort Comparison", "High Risk Deep Dive"]
)

# ===============================
# PAGE 1 — Population Overview
# ===============================

if page == "Population Overview":

    st.header("Population Overview")

    col1, col2, col3 = st.columns(3)

    total_patients = pd.read_sql("SELECT COUNT(*) FROM staging.patients;", engine).iloc[0,0]
    total_encounters = pd.read_sql("SELECT COUNT(*) FROM staging.encounters;", engine).iloc[0,0]
    total_observations = pd.read_sql("SELECT COUNT(*) FROM staging.observations;", engine).iloc[0,0]

    col1.metric("Total Patients", total_patients)
    col2.metric("Total Encounters", total_encounters)
    col3.metric("Total Observations", total_observations)

    st.subheader("Risk Distribution")

    risk_df = pd.read_sql("""
        SELECT risk_level, COUNT(*) AS count
        FROM analytics.risk_scores
        GROUP BY risk_level
    """, engine)

    st.bar_chart(risk_df.set_index("risk_level"))


# ===============================
# PAGE 2 — Cohort Comparison
# ===============================

elif page == "Cohort Comparison":

    st.header("Diabetic vs Non-Diabetic Comparison")

    cohort_query = """
    SELECT
        CASE WHEN has_diabetes = 1 THEN 'Diabetic'
             ELSE 'Non-Diabetic'
        END AS group_type,
        AVG(total_encounters) AS avg_encounters,
        AVG(avg_glucose) AS avg_glucose,
        AVG(avg_bmi) AS avg_bmi
    FROM analytics.patient_summary
    GROUP BY group_type;
    """

    cohort_df = pd.read_sql(cohort_query, engine)

    st.dataframe(cohort_df)

    st.subheader("Average Encounters")
    st.bar_chart(cohort_df.set_index("group_type")["avg_encounters"])

    st.subheader("Average Glucose")
    st.bar_chart(cohort_df.set_index("group_type")["avg_glucose"])

    st.subheader("Average BMI")
    st.bar_chart(cohort_df.set_index("group_type")["avg_bmi"])


# ===============================
# PAGE 3 — High Risk Deep Dive
# ===============================

elif page == "High Risk Deep Dive":

    st.header("High Risk Population Analysis")

    high_risk_count = pd.read_sql("""
        SELECT COUNT(*) 
        FROM analytics.risk_scores
        WHERE risk_level = 'High Risk';
    """, engine).iloc[0,0]

    st.metric("High Risk Patients", high_risk_count)

    st.subheader("Top Conditions in High Risk Patients")

    top_conditions_query = """
    SELECT
        c.description,
        COUNT(*) AS count
    FROM staging.conditions c
    JOIN analytics.risk_scores r
        ON c.patient_id = r.patient_id
    WHERE r.risk_level = 'High Risk'
    GROUP BY c.description
    ORDER BY count DESC
    LIMIT 10;
    """

    top_conditions_df = pd.read_sql(top_conditions_query, engine)
    st.bar_chart(top_conditions_df.set_index("description"))

    st.subheader("Most Frequent Observations in High Risk")

    top_obs_query = """
    SELECT
        o.description,
        COUNT(*) AS count
    FROM staging.observations o
    JOIN analytics.risk_scores r
        ON o.patient_id = r.patient_id
    WHERE r.risk_level = 'High Risk'
    GROUP BY o.description
    ORDER BY count DESC
    LIMIT 10;
    """

    top_obs_df = pd.read_sql(top_obs_query, engine)
    st.bar_chart(top_obs_df.set_index("description"))
