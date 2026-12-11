"""
WSB Pizzeria - 3-tier cloud application
  Presentation tier : Flask/Jinja2 template + JavaScript (templates/index.html)
  Application tier  : Flask REST API (CRUD) - this file
  Data tier         : PostgreSQL (configured only via the DATABASE_URL env variable)

Author: Ilker Erdogan
"""
import os
import socket
import time

from dotenv import load_dotenv
from flask import Flask, jsonify, render_template, request
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import text
from sqlalchemy.exc import OperationalError

# Load environment variables from .env (only used locally - never committed / baked into the image)
load_dotenv()

app = Flask(__name__)

# --- Configuration (12-factor: everything comes from environment variables) ---
db_url = os.environ.get("DATABASE_URL", "sqlite:///pizzeria.db")
# Render / Heroku style URLs start with postgres:// - SQLAlchemy needs postgresql+psycopg2://
if db_url.startswith("postgres://"):
    db_url = db_url.replace("postgres://", "postgresql+psycopg2://", 1)
elif db_url.startswith("postgresql://"):
    db_url = db_url.replace("postgresql://", "postgresql+psycopg2://", 1)

app.config["SQLALCHEMY_DATABASE_URI"] = db_url
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False
app.config["SQLALCHEMY_ENGINE_OPTIONS"] = {"pool_pre_ping": True}

APP_VERSION = os.environ.get("APP_VERSION", "1.0")
HOSTNAME = socket.gethostname()  # container / pod name - shows which replica answered

db = SQLAlchemy(app)


# --- Database models ---
class Pizza(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(50), nullable=False)
    description = db.Column(db.String(200), nullable=False)
    price = db.Column(db.Float, nullable=False)

    def to_dict(self):
        return {"id": self.id, "name": self.name, "description": self.description, "price": self.price}


class Topping(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(50), nullable=False)
    price = db.Column(db.Float, nullable=False)

    def to_dict(self):
        return {"id": self.id, "name": self.name, "price": self.price}


class Order(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    pizza_name = db.Column(db.String(50), nullable=False)
    toppings = db.Column(db.String(300), nullable=False, default="")
    total = db.Column(db.Float, nullable=False)
    created_at = db.Column(db.DateTime, server_default=db.func.now())

    def to_dict(self):
        return {
            "id": self.id,
            "pizza_name": self.pizza_name,
            "toppings": self.toppings,
            "total": self.total,
            "created_at": self.created_at.isoformat() if self.created_at else None,
        }


# --- Database initialisation (with retry: the DB container/pod may start later than the app) ---
def init_db(retries: int = 15, delay: float = 2.0) -> None:
    for attempt in range(1, retries + 1):
        try:
            with app.app_context():
                db.create_all()
                if not Pizza.query.first():
                    db.session.add_all([
                        Pizza(name="Margherita", description="Tomato sauce, mozzarella cheese, fresh basil", price=25.0),
                        Pizza(name="Pepperoni", description="Tomato sauce, mozzarella cheese, spicy pepperoni salami", price=32.0),
                        Pizza(name="Capricciosa", description="Tomato sauce, mozzarella cheese, mushrooms, ham", price=34.0),
                        Pizza(name="Hawaiian", description="Tomato sauce, mozzarella cheese, ham, pineapple", price=30.0),
                    ])
                if not Topping.query.first():
                    db.session.add_all([
                        Topping(name="Extra cheese", price=5.0),
                        Topping(name="Garlic sauce", price=3.0),
                        Topping(name="Jalapeno peppers", price=4.0),
                        Topping(name="Mushrooms", price=4.0),
                    ])
                db.session.commit()
            print(f"[init_db] database ready (attempt {attempt})", flush=True)
            return
        except OperationalError as exc:
            print(f"[init_db] database not ready (attempt {attempt}/{retries}): {exc.orig}", flush=True)
            time.sleep(delay)
    raise RuntimeError("Could not connect to the database")


init_db()


def _validate_pizza(data, partial=False):
    errors = []
    if not partial or "name" in data:
        if not str(data.get("name", "")).strip():
            errors.append("name is required")
    if not partial or "description" in data:
        if not str(data.get("description", "")).strip():
            errors.append("description is required")
    if not partial or "price" in data:
        try:
            if float(data.get("price")) <= 0:
                errors.append("price must be > 0")
        except (TypeError, ValueError):
            errors.append("price must be a number")
    return errors


# --- Presentation tier ---
@app.route("/")
def index():
    pizzas = Pizza.query.order_by(Pizza.id).all()
    toppings = Topping.query.order_by(Topping.id).all()
    return render_template("index.html", pizzas=pizzas, toppings=toppings, version=APP_VERSION, hostname=HOSTNAME)


# --- REST API: Pizza CRUD ---
@app.route("/api/pizzas", methods=["GET"])
def list_pizzas():
    return jsonify([p.to_dict() for p in Pizza.query.order_by(Pizza.id).all()])


@app.route("/api/pizzas/<int:pizza_id>", methods=["GET"])
def get_pizza(pizza_id):
    pizza = db.session.get(Pizza, pizza_id)
    if pizza is None:
        return jsonify({"error": "pizza not found"}), 404
    return jsonify(pizza.to_dict())


@app.route("/api/pizzas", methods=["POST"])
def create_pizza():
    data = request.get_json(silent=True) or {}
    errors = _validate_pizza(data)
    if errors:
        return jsonify({"errors": errors}), 400
    pizza = Pizza(name=data["name"].strip(), description=data["description"].strip(), price=float(data["price"]))
    db.session.add(pizza)
    db.session.commit()
    return jsonify(pizza.to_dict()), 201


@app.route("/api/pizzas/<int:pizza_id>", methods=["PUT"])
def update_pizza(pizza_id):
    pizza = db.session.get(Pizza, pizza_id)
    if pizza is None:
        return jsonify({"error": "pizza not found"}), 404
    data = request.get_json(silent=True) or {}
    errors = _validate_pizza(data, partial=True)
    if errors:
        return jsonify({"errors": errors}), 400
    if "name" in data:
        pizza.name = data["name"].strip()
    if "description" in data:
        pizza.description = data["description"].strip()
    if "price" in data:
        pizza.price = float(data["price"])
    db.session.commit()
    return jsonify(pizza.to_dict())


@app.route("/api/pizzas/<int:pizza_id>", methods=["DELETE"])
def delete_pizza(pizza_id):
    pizza = db.session.get(Pizza, pizza_id)
    if pizza is None:
        return jsonify({"error": "pizza not found"}), 404
    db.session.delete(pizza)
    db.session.commit()
    return jsonify({"status": "deleted", "id": pizza_id})


# --- REST API: toppings & orders ---
@app.route("/api/toppings", methods=["GET"])
def list_toppings():
    return jsonify([t.to_dict() for t in Topping.query.order_by(Topping.id).all()])


@app.route("/api/orders", methods=["GET"])
def list_orders():
    return jsonify([o.to_dict() for o in Order.query.order_by(Order.id.desc()).limit(50).all()])


@app.route("/order", methods=["POST"])
@app.route("/api/orders", methods=["POST"])
def place_order():
    data = request.get_json(silent=True) or {}
    pizza = db.session.get(Pizza, data.get("pizza_id")) if data.get("pizza_id") else None
    if pizza is None:
        return jsonify({"status": "error", "message": "valid pizza_id is required"}), 400
    toppings = Topping.query.filter(Topping.id.in_(data.get("topping_ids") or [])).all()
    total = pizza.price + sum(t.price for t in toppings)
    order = Order(pizza_name=pizza.name, toppings=", ".join(t.name for t in toppings), total=total)
    db.session.add(order)
    db.session.commit()
    return jsonify({"status": "success", "message": "Order placed successfully!", "order": order.to_dict()}), 201


# --- Monitoring: health check (used by Docker / Kubernetes probes) ---
@app.route("/health", methods=["GET"])
def health_check():
    try:
        db.session.execute(text("SELECT 1"))
        return jsonify({"status": "ok", "db": "connected", "version": APP_VERSION, "host": HOSTNAME}), 200
    except Exception as exc:  # noqa: BLE001
        return jsonify({"status": "error", "db": str(exc), "version": APP_VERSION, "host": HOSTNAME}), 500


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    debug = os.environ.get("FLASK_DEBUG", "0") == "1"
    app.run(host="0.0.0.0", port=port, debug=debug)
